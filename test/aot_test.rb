require_relative "test_helper"
require "tmpdir"
require_relative "../tools/aot"

# tools/aot.rb turns a Perl program into one Ruby file that needs nothing
# but itself (the Runtime is inlined), which is what an AOT compiler such as
# spinel takes. The file must still behave like the Perl program.
class AotSourceTest < Minitest::Test
  def perl_out(path)
    out, status = Open3.capture2("/usr/bin/perl", path)
    raise "perl failed" unless status.success?
    out
  end

  def test_standalone_source_prints_what_perl_prints
    %w[fib.pl fizzbuzz.pl strings.pl].each do |name|
      pl = File.expand_path("fixtures/#{name}", __dir__)
      Tempfile.create(["aot", ".rb"]) do |f|
        f.write(Aot.source(File.read(pl)))
        f.flush
        out, status = run_mruby(f.path)
        assert status.success?, out
        assert_equal perl_out(pl), out, name
      end
    end
  end

  def test_runtime_reaches_kernel_print_only_through_the_top_level_helper
    src = Aot.source("print 1;")
    assert_equal 1, src.scan("Kernel.print").size
    assert src.start_with?("module Ppism\nend\n#{Aot::WRITE_HELPER}")
  end
end

# The iOS REPL compares the interpreter with the AOT build of the same Perl,
# so it needs the interpreter's output as a String rather than on stdout.
class CaptureTest < Minitest::Test
  def perl_out(path)
    out, status = Open3.capture2("/usr/bin/perl", path)
    raise "perl failed" unless status.success?
    out
  end

  def test_capture_returns_the_output_and_prints_nothing
    %w[fib.pl fizzbuzz.pl strings.pl].each do |name|
      pl = File.expand_path("fixtures/#{name}", __dir__)
      out, status = run_mruby_code(<<~RUBY)
        got = Ppism.capture(#{File.read(pl).inspect}, parser: :descent)
        print "<<", got, ">>"
      RUBY
      assert status.success?, out
      assert_equal "<<#{perl_out(pl)}>>", out, name
    end
  end

  def test_output_goes_to_stdout_again_after_a_capture
    out, status = run_mruby_code(<<~RUBY)
      Ppism.capture("print 1;")
      Ppism.run("print 2;")
    RUBY
    assert status.success?, out
    assert_equal "2", out
  end
end

# Aot.kernel makes the input of spinel-mrbgem, which exports the module methods it
# is given to a picoruby mrbgem and runs the file's top-level statements once
# when the VM opens. So the Perl program must run only when called.
class AotKernelTest < Minitest::Test
  FIXTURES = %w[fib.pl fizzbuzz.pl strings.pl]

  def fixture(name) = File.expand_path("fixtures/#{name}", __dir__)

  def perl_out(path)
    out, status = Open3.capture2("/usr/bin/perl", path)
    raise "perl failed" unless status.success?
    out
  end

  def run_kernel(pl, call)
    run_mruby_code(Aot.kernel(File.read(pl), "prog_pl") + "\n" + call)
  end

  def test_loading_the_kernel_runs_nothing
    out, status = run_kernel(fixture("fib.pl"), "")
    assert status.success?, out
    assert_equal "", out
  end

  def test_calling_it_returns_what_perl_prints_each_time
    FIXTURES.each do |name|
      out, status = run_kernel(fixture(name), "print ProgPl.run\nprint ProgPl.run\n")
      assert status.success?, out
      assert_equal perl_out(fixture(name)) * 2, out, name
    end
  end

  def test_source_entry_returns_the_perl_text
    pl = fixture("strings.pl")
    out, status = run_kernel(pl, "print ProgPl.source\n")
    assert status.success?, out
    assert_equal File.read(pl), out
  end

  # spinel-mrbgem reads each entry's type from the #: comment above its def.
  def test_the_module_holds_the_two_entries_typed_as_returning_a_string
    require "prism"
    rb = Aot.kernel(File.read(fixture("fib.pl")), "prog_pl")
    mod = Prism.parse(rb).value.statements.body.grep(Prism::ModuleNode).find { _1.name == :ProgPl }
    assert_equal %i[run source], mod.body.body.map(&:name)
    assert_equal 2, rb.scan("  #: () -> String\n  def self.").size
  end
end

# R2P2-darwin's build calls the CLI with a Perl file and a directory; the
# kernel is the file's basename with _pl, so `sub fib` in fib.pl does not
# collide with it, and its module is FibPl.
class AotKernelCliTest < Minitest::Test
  def test_writes_the_kernel_named_after_the_perl_file
    pl = File.expand_path("fixtures/fib.pl", __dir__)
    Dir.mktmpdir do |dir|
      _, status = Open3.capture2e("ruby", File.expand_path("../tools/aot.rb", __dir__), "kernel", pl, dir)
      assert status.success?
      assert_equal [Aot.kernel(File.read(pl), "fib_pl")], Dir[File.join(dir, "*")].map { File.read(_1) }
      assert_equal "FibPl", Aot.kernel_module("fib_pl")
    end
  end
end

# The kernel goes through the spinel-mrbgem in vendor/ (picorake vendor) into a
# gem that exports both entries; spinel compiles it when mruby is built.
class AotSpinelMrbgemTest < Minitest::Test
  VENDOR = File.expand_path("../vendor", __dir__)

  def test_spinel_mrbgem_makes_a_gem_of_the_kernel
    cli = File.join(VENDOR, "spinel-mrbgem", "spinel-mrbgem.rb")
    spinel = File.join(VENDOR, "spinel", "bin", "spinel")
    skip "run picorake vendor first" unless File.exist?(cli) && File.executable?(spinel)
    pl = File.expand_path("fixtures/fib.pl", __dir__)
    Dir.mktmpdir do |dir|
      _, status = Open3.capture2e("ruby", File.expand_path("../tools/aot.rb", __dir__), "kernel", pl, dir)
      assert status.success?
      out, status = Open3.capture2e({ "SPINEL" => spinel }, "ruby", cli, File.join(dir, "fib_pl.rb"),
                                    "FibPl.run", "FibPl.source", "-o", "fib_pl", "-d", dir)
      assert status.success?, out
      gem = File.join(dir, "picoruby-fib_pl")
      assert_equal Aot.kernel(File.read(pl), "fib_pl"), File.read(File.join(gem, "kernel", "fib_pl.rb"))
      assert_includes File.read(File.join(gem, "mrbgem.rake")), %(entries: ["FibPl.run", "FibPl.source"])
    end
  end
end

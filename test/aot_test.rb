require_relative "test_helper"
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

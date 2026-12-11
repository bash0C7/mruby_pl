require_relative "r2p/helper"

# picoruby-ppism-r2p: Ruby -> Perl on mruby gives the Perl CRuby gives.
class R2PMrubyTest < Minitest::Test
  def mruby_convert(src)
    Tempfile.create(["r2p", ".rb"]) do |f|
      f.write(src)
      f.flush
      run_mruby_code(<<~RUBY)
        begin
          print Ppism::RubyToPerl.convert(File.open(#{f.path.inspect}) { |io| io.read })
        rescue Ppism::RubyToPerl::Unsupported => e
          print "Unsupported: \#{e.message}"
        end
      RUBY
    end
  end

  def assert_same_perl(src)
    out, status = mruby_convert(src)
    assert status.success?, out
    assert_equal Ppism::RubyToPerl.convert(src), out
  end

  Dir[File.expand_path("r2p/fixtures/*.rb", __dir__)].sort.each do |path|
    define_method("test_#{File.basename(path, ".rb")}") do
      assert_same_perl(File.read(path))
    end
  end

  def test_while_modifier_and_block_forms
    assert_same_perl("i = 0\ni += 1 while i < 3\nwhile i < 6\n  i += 1\nend\nputs i\n")
  end

  def test_unsupported_reports_the_same_line
    e = assert_raises(Ppism::RubyToPerl::Unsupported) { Ppism::RubyToPerl.convert("x = 1\nmodule Foo; end\n") }
    out, status = mruby_convert("x = 1\nmodule Foo; end\n")
    assert status.success?, out
    assert_equal "Unsupported: #{e.message}", out
  end
end

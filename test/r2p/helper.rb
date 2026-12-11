require_relative "../test_helper"
require_relative "../../lib/ppism/ruby_to_perl"
require "rbconfig"

# The answer key for Ruby -> Perl is the Ruby itself: the converted Perl,
# run by /usr/bin/perl, must print exactly what CRuby prints.
module R2PAssertions
  PERL = "/usr/bin/perl"

  def ruby_output(src)
    out, err, status = Open3.capture3(RbConfig.ruby, "--disable-gems", "-e", src)
    raise "ruby failed: #{err}" unless status.success?
    out
  end

  def perl_run(perl)
    Open3.capture3(PERL, "-", stdin_data: perl)
  end

  def assert_same_as_ruby(src)
    expected = ruby_output(src)
    perl = Ppism::RubyToPerl.convert(src)
    out, err, status = perl_run(perl)
    assert status.success?, "perl failed for:\n#{src}\n--- perl\n#{perl}\n--- stderr\n#{err}"
    assert_equal "", err, "perl warned for:\n#{src}\n--- perl\n#{perl}"
    assert_equal expected, out, "for:\n#{src}\n--- perl\n#{perl}"
    perl
  end

  def assert_unsupported(src, pattern)
    e = assert_raises(Ppism::RubyToPerl::Unsupported) { Ppism::RubyToPerl.convert(src) }
    assert_match pattern, e.message
    e
  end

  # The program part of the Perl, without the header and the helpers.
  def perl_body(src)
    Ppism::RubyToPerl.convert(src).split("\n\n", 2)[1].split("\n# ---", 2)[0].strip
  end
end

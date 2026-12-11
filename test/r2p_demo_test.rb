require_relative "r2p/helper"

# Ppism::RubyToPerl.demo is what the iPhone REPL calls for Ruby -> Perl: the
# Perl first, then what the Ruby prints, and problems as text, not raised.
class R2PDemoTest < Minitest::Test
  RUBY = "x = 6 * 7\nputs \"x=\#{x}\"\n"

  def test_demo_prints_the_perl_then_the_program_output
    out, = capture_io { Ppism::RubyToPerl.demo(RUBY) }
    perl_part, output_part = out.split("# Output\n", 2)
    assert perl_part.start_with?("# Perl (ruby_to_perl)\n"), out
    assert_includes perl_part, "my $x = 6 * 7;"
    assert_equal "x=42\n", output_part
  end

  def test_demo_reports_what_it_cannot_convert_as_text
    out, = capture_io { Ppism::RubyToPerl.demo("module Foo; end\n") }
    assert_match(/\Anot converted: line 1: /, out)
  end

  def test_demo_reports_a_runtime_error_as_text
    out, = capture_io { Ppism::RubyToPerl.demo("puts 1\nputs 10 / 0\n") }
    assert_match(/# Output\n1\nZeroDivisionError: /, out)
  end

  def test_demo_runs_on_mruby
    out, status = run_mruby_code("Ppism::RubyToPerl.demo(#{RUBY.inspect})\n")
    assert status.success?, out
    cruby, = capture_io { Ppism::RubyToPerl.demo(RUBY) }
    assert_equal cruby, out
  end

  def test_demo_on_mruby_reports_an_integer_mruby_cannot_hold_as_text
    out, status = run_mruby_code(%(Ppism::RubyToPerl.demo("x = 100000000000000000000\\nputs x\\n")\n))
    assert status.success?, out
    assert_match(/\Anot converted: RangeError: /, out)
  end
end

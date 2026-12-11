require_relative "r2p/helper"

# Ppism::RubyToPerl.demo is what the iPhone REPL calls for Ruby -> Perl: the
# Perl first, then what the Ruby prints, and problems as text, not raised.
class R2PDemoTest < Minitest::Test
  include R2PAssertions
  RUBY = "x = 6 * 7\nputs \"x=\#{x}\"\n"

  def test_demo_prints_the_perl_then_the_program_output
    out, = capture_io { Ppism::RubyToPerl.demo(RUBY) }
    perl_part, output_part = out.split("# Output\n", 2)
    assert perl_part.start_with?("# Perl (ruby_to_perl)\n"), out
    assert_includes perl_part, "my $x = 6 * 7;"
    assert_equal "x=42\nround trip (Perl -> ppism -> Ruby): OK\n", output_part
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

  def test_demo_ends_an_output_without_a_newline_before_the_round_trip_line
    out, = capture_io { Ppism::RubyToPerl.demo("print 1\n") }
    assert out.end_with?("# Output\n1\nround trip (Perl -> ppism -> Ruby): OK\n"), out
  end

  # The Ruby's output is collected by Sandbox, standing in for Kernel's
  # printing methods; it must be byte for byte what Ruby prints.
  SANDBOX_CASES = [
    "puts 1, [2, [3, []]], nil, \"a\\n\"\nputs\n",
    "print 1, nil, \"x\"\nprint\n",
    "p 1, \"s\", [1, nil]\nx = p(5)\np\nputs x\n",
    "printf(\"%05.2f|%-3s|%d\\n\", 3.14159, \"a\", 7)\n",
  ]

  def test_sandbox_prints_what_ruby_prints
    SANDBOX_CASES.each do |src|
      assert_equal ruby_output(src), Ppism::RubyToPerl::Sandbox.run(src), src
    end
  end

  def test_sandbox_keeps_the_output_before_an_error_on_mruby
    out, status = run_mruby_code(%(print Ppism::RubyToPerl::Sandbox.run("puts 1\\nraise ArgumentError, 'bad'\\n")))
    assert status.success?, out
    assert_equal "1\nArgumentError: bad\n", out
  end
end

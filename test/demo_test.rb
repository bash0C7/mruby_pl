require_relative "test_helper"

# Ppism.demo is what the iPhone REPL calls: it must show the program's output
# first and the generated Ruby after it, and report problems as text instead
# of raising.
class DemoTest < Minitest::Test
  PERL = "my $x = 6 * 7;\nprint \"x=$x\\n\";\n"

  def test_demo_prints_program_output_then_generated_ruby
    out, = capture_io { Ppism.demo(PERL, :descent) }
    output_part, ruby_part = out.split("# Ruby (descent)\n", 2)
    assert_equal "# Output\nx=42\n", output_part
    assert_includes ruby_part, "mul(6, 7)"
  end

  def test_demo_starts_the_ruby_header_on_its_own_line_after_unterminated_output
    out, = capture_io { Ppism.demo('print "no newline";', :descent) }
    assert_includes out, "no newline\n# Ruby (descent)\n"
  end

  def test_demo_reports_a_parse_error_as_text
    out, = capture_io { Ppism.demo("my $x = ;", :descent) }
    assert_match(/\Aparse error: line 1: /, out)
  end

  def test_demo_reports_a_runtime_error_as_text
    out, = capture_io { Ppism.demo("die \"boom\\n\";", :descent) }
    assert_includes out, "boom"
  end

  def test_demo_runs_with_every_parser_on_mruby
    code = Ppism.available_parsers.map { |p| "Ppism.demo(#{PERL.inspect}, :#{p})\n" }.join
    out, status = run_mruby_code(code)
    assert status.success?, out
    assert_equal Ppism.available_parsers.size, out.scan("x=42\n").size, out
  end
end

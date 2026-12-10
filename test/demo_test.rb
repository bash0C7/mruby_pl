require_relative "test_helper"

# Ppism.demo is what the iPhone REPL calls: it must show the generated Ruby
# and the program's output, and report problems as text instead of raising.
class DemoTest < Minitest::Test
  PERL = "my $x = 6 * 7;\nprint \"x=$x\\n\";\n"

  def test_demo_prints_generated_ruby_then_program_output
    out, = capture_io { Ppism.demo(PERL, :descent) }
    ruby_part, output_part = out.split("# Output\n", 2)
    assert_match(/\A# Ruby \(descent\)\n/, ruby_part)
    assert_includes ruby_part, "mul(6, 7)"
    assert_equal "x=42\n", output_part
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

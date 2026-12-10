require_relative "test_helper"

class MrubySmokeTest < Minitest::Test
  def test_mruby_knows_ppism_lexer
    out, status = run_mruby_code('p Ppism.lex("1;").size')
    assert status.success?, out
    assert_equal "3\n", out
  end
end

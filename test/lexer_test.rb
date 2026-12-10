require_relative "test_helper"

class LexerTest < Minitest::Test
  def lex(src)
    Ppism::Lexer.new(src).tokens.map { |t| [t[0], t[1]] }
  end

  def test_scalar_assignment_is_split_into_my_var_op_num_semicolon
    assert_equal [[:ident, "my"], [:scalar, "x"], [:op, "="], [:num, 42], [:op, ";"], [:eof, nil]],
                 lex("my $x = 42;")
  end

  def test_double_quoted_string_keeps_raw_body_for_later_interpolation
    assert_equal [[:dstr, "hi $x\\n"], [:eof, nil]], lex('"hi $x\n"')
  end

  def test_single_quoted_string_is_literal
    assert_equal [[:str, "a$b\\n"], [:eof, nil]], lex(%q('a$b\n'))
  end

  def test_single_quoted_string_unescapes_quote_and_backslash
    assert_equal [[:str, "it's \\"], [:eof, nil]], lex(%q('it\'s \\\\'))
  end

  def test_comments_are_skipped
    assert_equal [[:num, 1], [:eof, nil]], lex("# hello\n1 # tail")
  end

  def test_multichar_operators_are_longest_match
    assert_equal %w[== != <= >= .= += -= && || .. ++ -- => ** <=>],
                 lex("== != <= >= .= += -= && || .. ++ -- => ** <=>").map { |t| t[1] }.compact
  end

  def test_array_and_hash_sigils
    assert_equal [[:array, "a"], [:op, ","], [:hash, "h"], [:op, ","], [:array, "_"], [:eof, nil]], lex("@a, %h, @_")
  end

  def test_array_length_sigil
    assert_equal [[:arylen, "a"], [:eof, nil]], lex("$#a")
  end

  def test_float_literal
    assert_equal [[:num, 1.5], [:eof, nil]], lex("1.5")
  end

  def test_range_after_integer_is_not_a_float
    assert_equal [[:num, 1], [:op, ".."], [:num, 3], [:eof, nil]], lex("1..3")
  end

  def test_percent_after_value_is_modulo
    assert_equal [[:scalar, "a"], [:op, "%"], [:num, 2], [:eof, nil]], lex("$a % 2")
  end

  def test_qw_list
    assert_equal [[:qw, ["a", "b", "c"]], [:eof, nil]], lex("qw(a b c)")
  end

  def test_lex_api_returns_same_tokens_as_lexer
    assert_equal Ppism::Lexer.new("1;").tokens, Ppism.lex("1;")
  end

  def test_line_numbers_are_tracked
    toks = Ppism::Lexer.new("1;\n2;").tokens
    assert_equal [1, 1, 2, 2, 2], toks.map { |t| t[2] }
  end
end

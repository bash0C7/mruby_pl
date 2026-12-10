require_relative "test_helper"

# Tokens for the Perl added after M0: number forms, quote-like operators,
# heredocs, POD, regex literals and the newer operators.
class LexerMoreTest < Minitest::Test
  def lex(src)
    Ppism::Lexer.new(src).tokens.map { |t| [t[0], t[1]] }[0...-1]
  end

  def test_number_forms
    assert_equal [[:num, 1000.0], [:num, 255], [:num, 493], [:num, 5], [:num, 1.5e-3], [:num, 1000000]],
                 lex("1e3 0xff 0755 0b101 1.5e-3 1_000_000")
  end

  def test_zero_and_float_starting_with_zero
    assert_equal [[:num, 0], [:num, 0.5]], lex("0 0.5")
  end

  def test_q_and_qq_with_nesting_delimiters
    assert_equal [[:str, "a'b"], [:dstr, "n=$n"], [:str, "x(y)z"]], lex("q(a'b) qq{n=$n} q(x(y)z)")
  end

  def test_heredoc_double_quoted_and_rest_of_line
    assert_equal [[:ident, "print"], [:dstr, "n is $n\n"], [:op, ";"], [:ident, "print"], [:num, 1]],
                 lex("print <<\"EOT\";\nn is $n\nEOT\nprint 1")
  end

  def test_heredoc_bare_word_is_double_quoted_and_single_quoted_is_literal
    assert_equal [[:dstr, "a\n"], [:op, ","], [:str, "$b\n"]], lex("<<EOT, <<'X'\na\nEOT\n$b\nX\n")
  end

  def test_indented_heredoc_strips_the_terminator_indent
    assert_equal [[:dstr, "one\n  two\n"]], lex("<<~EOT\n    one\n      two\n    EOT\n")
  end

  def test_pod_is_skipped
    assert_equal [[:num, 1], [:op, ";"], [:num, 2]], lex("1;\n=pod\n\nx\n\n=cut\n2")
  end

  def test_regex_match_after_operator_and_after_word
    assert_equal [[:scalar, "s"], [:op, "=~"], [:match, ["a\\d+", "gi"]], [:ident, "split"], [:match, [",", ""]]],
                 lex("$s =~ /a\\d+/gi split /,/")
  end

  def test_division_after_value_stays_an_operator
    assert_equal [[:scalar, "a"], [:op, "/"], [:num, 2], [:op, "//"], [:num, 3]], lex("$a / 2 // 3")
  end

  def test_m_s_tr_and_qr_with_other_delimiters
    assert_equal [[:match, ["x", "i"]], [:subst, ["a", "b", "g"]], [:subst, ["(\\w+)", "<$1>", "e"]],
                  [:trans, ["a-z", "A-Z", ""]], [:trans, ["a", "", "d"]], [:qr, ["\\d", ""]]],
                 lex("m{x}i s/a/b/g s{(\\w+)}{<$1>}e tr/a-z/A-Z/ y/a//d qr/\\d/")
  end

  def test_new_operators
    assert_equal %w[// //= &= |= ^= <<= >>= << >> & | ^ ~ x= ... ->],
                 lex("$a // $a //= $a &= $a |= $a ^= $a <<= $a >>= $a << $a >> $a & $a | $a ^ ~$a x= $a ... ->").reject { |t| t[0] == :scalar }.map { |t| t[1] }
  end

  def test_special_variables
    assert_equal [[:scalar, "1"], [:scalar, "&"], [:scalar, "@"], [:scalar, "0"], [:scalar, ","], [:scalar, "\""], [:scalar, "!"]],
                 lex("$1 $& $@ $0 $, $\" $!")
  end

  def test_deref_sigils_are_operators
    assert_equal [[:op, "@"], [:scalar, "r"], [:op, "@"], [:op, "{"], [:scalar, "r"], [:op, "}"], [:op, "$"], [:scalar, "r"],
                  [:op, "$#"], [:scalar, "r"], [:op, "%"], [:scalar, "h"]],
                 lex('@$r @{$r} $$r $#$r %$h')
  end

  def test_postfix_deref
    assert_equal [[:scalar, "r"], [:op, "->"], [:op, "@*"], [:scalar, "h"], [:op, "->"], [:op, "%*"]], lex("$r->@* $h->%*")
  end

  def test_package_qualified_words
    assert_equal [[:ident, "Foo::bar"], [:ident, "List::Util"]], lex("Foo::bar List::Util")
  end

  def test_hash_sigil_after_a_word_is_a_hash
    assert_equal [[:ident, "my"], [:hash, "h"], [:ident, "keys"], [:hash, "h"]], lex("my %h keys %h")
  end

  def test_readline
    assert_equal [[:readline, "STDIN"], [:op, ","], [:readline, "$fh"]], lex("<STDIN>, <$fh>")
  end
end

class LexerTailTest < Minitest::Test
  def test_end_and_data_markers_stop_the_program_text
    lexer = Ppism::Lexer.new("print 1;\n__DATA__\nx\ny\n")
    assert_equal [[:ident, "print"], [:num, 1], [:op, ";"]], lexer.tokens.map { |t| [t[0], t[1]] }[0...-1]
    assert_equal "x\ny\n", lexer.data
  end

  def test_logical_xor_operator
    assert_equal [:op, "^^"], Ppism::Lexer.new("$a ^^ $b").tokens[1][0, 2]
  end
end

class LexerNamedCapturesTest < Minitest::Test
  def test_percent_plus_is_the_named_capture_hash
    assert_equal [[:ident, "keys"], [:hash, "+"]], Ppism::Lexer.new("keys %+").tokens.map { |t| [t[0], t[1]] }[0...-1]
  end
end

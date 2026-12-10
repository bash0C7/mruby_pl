require_relative "test_helper"

class DescentStmtTest < Minitest::Test
  def stmts(src)
    result = Ppism.parse(src)
    assert result.success?, result.errors.map(&:message).join(", ")
    result.value[1]
  end

  def stmt(src) = stmts(src)[0]
  def n(v) = [:num, v, 1]
  def sv(name) = [:sv, name, 1]
  def blk(*s) = [:block, s, 1]

  def test_if_elsif_else_chain
    assert_equal [:if, [[sv("a"), blk(n(1))], [sv("b"), blk(n(2))]], blk(n(3)), 1],
                 stmt("if ($a) { 1; } elsif ($b) { 2; } else { 3; }")
  end

  def test_if_without_else
    assert_equal [:if, [[sv("a"), blk(n(1))]], nil, 1], stmt("if ($a) { 1 }")
  end

  def test_unless_becomes_negated_if
    assert_equal [:if, [[[:not, sv("a"), 1], blk(n(1))]], nil, 1], stmt("unless ($a) { 1; }")
  end

  def test_until_becomes_negated_while
    assert_equal [:while, [:not, sv("a"), 1], blk(n(1)), 1], stmt("until ($a) { 1; }")
  end

  def test_while
    assert_equal [:while, sv("a"), blk(n(1)), 1], stmt("while ($a) { 1; }")
  end

  def test_postfix_if
    assert_equal [:if, [[sv("a"), blk([:call, "print", [[:str, "x", 1]], 1])]], nil, 1],
                 stmt('print "x" if $a;')
  end

  def test_postfix_unless
    assert_equal [:if, [[[:not, sv("a"), 1], blk([:call, "print", [[:str, "x", 1]], 1])]], nil, 1],
                 stmt('print "x" unless $a;')
  end

  def test_c_style_for
    assert_equal [:cfor,
                  [:assign, "=", [:my, [sv("i")], 1], n(0), 1],
                  [:binop, "<", sv("i"), n(3), 1],
                  [:postfix, "++", sv("i"), 1],
                  blk, 1],
                 stmt("for (my $i = 0; $i < 3; $i++) { }")
  end

  def test_foreach_with_my
    assert_equal [:foreach, [:my, [sv("x")], 1], [:av, "a", 1], blk, 1], stmt("foreach my $x (@a) { }")
    assert_equal [:foreach, [:my, [sv("x")], 1], [:list, [[:range, n(1), n(3), 1]], 1], blk, 1],
                 stmt("for my $x (1..3) { }")
  end

  def test_sub_definition
    assert_equal [:sub, "add", blk([:return, [:binop, "+", [:elem, "_", n(0), 1], [:elem, "_", n(1), 1], 1], 1]), 1],
                 stmt("sub add { return $_[0] + $_[1]; }")
  end

  def test_bare_return
    assert_equal [:sub, "f", blk([:return, nil, 1]), 1], stmt("sub f { return; }")
  end

  def test_postfix_for_wraps_range_in_list_like_prefix_for
    assert_equal [:foreach, sv("_"), [:list, [[:range, n(1), n(3), 1]], 1], blk([:call, "print", [], 1]), 1], stmt("print for 1..3;")
  end

  def test_last_and_next
    assert_equal [:while, n(1), blk([:last, 1], [:next, 1]), 1], stmt("while (1) { last; next; }")
  end

  def test_use_strict_is_dropped
    assert_equal [n(1)], stmts("use strict; use warnings; use feature 'say'; 1;")
  end

  def test_interpolation_splits_variables
    assert_equal [:interp, [[:str, "a ", 1], sv("x"), [:str, " b\n", 1]], 1], stmt('"a $x b\n";')
  end

  def test_interpolation_takes_longest_variable_name
    assert_equal [:interp, [sv("xyz")], 1], stmt('"$xyz";')
  end

  def test_interpolation_braced_and_element
    assert_equal [:interp, [sv("x"), [:str, "y ", 1], [:elem, "a", n(0), 1]], 1], stmt('"${x}y $a[0]";')
  end

  def test_interpolation_array
    assert_equal [:interp, [[:av, "a", 1]], 1], stmt('"@a";')
  end

  def test_interpolation_escapes
    assert_equal [:str, "$x @a \\ \" \t", 1], stmt('"\$x \@a \\\\ \" \t";')
  end

  def test_interpolation_array_length
    assert_equal [:interp, [[:str, "n=", 1], [:arylen, "a", 1]], 1], stmt('"n=$#a";')
  end

  def test_lone_at_sign_is_literal
    assert_equal [:str, "a@ b", 1], stmt('"a@ b";')
  end

  def test_at_followed_by_word_interpolates_like_perl
    assert_equal [:interp, [[:str, "a", 1], [:av, "b", 1], [:str, ".c", 1]], 1], stmt('"a@b.c";')
  end

  def test_line_numbers_follow_statements
    assert_equal 2, stmts("1;\n2;")[1][-1]
  end

  def test_missing_close_brace_reports_error
    refute Ppism.parse("if (1) { 1;").success?
  end
end

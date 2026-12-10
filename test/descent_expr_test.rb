require_relative "test_helper"

class DescentExprTest < Minitest::Test
  def expr(src)
    result = Ppism.parse(src)
    assert result.success?, result.errors.map(&:message).join(", ")
    result.value[1][0]
  end

  def n(v) = [:num, v, 1]
  def sv(name) = [:sv, name, 1]

  def test_multiplication_binds_tighter_than_addition
    assert_equal [:binop, "+", n(1), [:binop, "*", n(2), n(3), 1], 1], expr("1 + 2 * 3;")
  end

  def test_power_is_right_associative
    assert_equal [:binop, "**", n(2), [:binop, "**", n(3), n(2), 1], 1], expr("2 ** 3 ** 2;")
  end

  def test_concat_and_plus_share_precedence_left_to_right
    assert_equal [:binop, "+", [:binop, ".", sv("a"), sv("b"), 1], n(1), 1], expr("$a . $b + 1;")
  end

  def test_string_comparison_operators_are_binops
    %w[eq ne lt gt le ge cmp].each do |op|
      assert_equal [:binop, op, sv("a"), sv("b"), 1], expr("$a #{op} $b;")
    end
  end

  def test_repeat_operator_x
    assert_equal [:binop, "x", [:str, "-", 1], n(3), 1], expr('"-" x 3;')
  end

  def test_assignment_is_right_associative
    assert_equal [:assign, "=", sv("a"), [:assign, "=", sv("b"), n(1), 1], 1], expr("$a = $b = 1;")
  end

  def test_compound_assignment
    assert_equal [:assign, ".=", sv("a"), [:str, "x", 1], 1], expr('$a .= "x";')
  end

  def test_low_precedence_or_binds_looser_than_assignment
    assert_equal [:or, [:assign, "=", sv("a"), n(1), 1], [:assign, "=", sv("b"), n(2), 1], 1],
                 expr("$a = 1 or $b = 2;")
  end

  def test_high_and_low_precedence_logical_operators
    assert_equal [:and, sv("a"), [:or, sv("b"), sv("c"), 1], 1], expr("$a && ($b || $c);")
    assert_equal [:not, sv("a"), 1], expr("not $a;")
  end

  def test_ternary
    assert_equal [:cond, sv("a"), n(1), n(2), 1], expr("$a ? 1 : 2;")
  end

  def test_pre_and_post_increment
    assert_equal [:unop, "++", sv("i"), 1], expr("++$i;")
    assert_equal [:postfix, "++", sv("i"), 1], expr("$i++;")
    assert_equal [:postfix, "--", sv("i"), 1], expr("$i--;")
  end

  def test_unary_minus_and_not
    assert_equal [:unop, "-", sv("a"), 1], expr("-$a;")
    assert_equal [:not, sv("a"), 1], expr("!$a;")
  end

  def test_unary_minus_binds_looser_than_power
    assert_equal [:unop, "-", [:binop, "**", n(2), n(2), 1], 1], expr("-2 ** 2;")
  end

  def test_range_and_list
    assert_equal [:list, [[:range, n(1), n(3), 1]], 1], expr("(1..3);")
    assert_equal [:list, [n(1), n(2)], 1], expr("(1, 2);")
  end

  def test_array_element_and_length
    assert_equal [:elem, "a", [:unop, "-", n(1), 1], 1], expr("$a[-1];")
    assert_equal [:arylen, "a", 1], expr("$#a;")
  end

  def test_function_call_with_parens
    assert_equal [:call, "foo", [n(1), n(2)], 1], expr("foo(1, 2);")
  end

  def test_list_operator_without_parens_takes_rest_of_statement
    assert_equal [:call, "push", [[:av, "a", 1], n(1)], 1], expr("push @a, 1;")
    assert_equal [:call, "print", [[:str, "x", 1], sv("y")], 1], expr('print "x", $y;')
  end

  def test_named_unary_scalar
    assert_equal [:call, "scalar", [[:av, "a", 1]], 1], expr("scalar(@a);")
  end

  def test_bare_shift_has_no_arguments
    assert_equal [:call, "shift", [], 1], expr("shift;")
  end

  def test_my_declaration_list
    assert_equal [:assign, "=", [:mylist, [sv("a"), sv("b")], 1], [:av, "_", 1], 1], expr("my ($a, $b) = @_;")
    assert_equal [:assign, "=", [:mylist, [sv("x")], 1], [:av, "_", 1], 1], expr("my ($x) = @_;")
    assert_equal [:assign, "=", [:my, [sv("x")], 1], n(1), 1], expr("my $x = 1;")
  end

  def test_qw_becomes_list_of_strings
    assert_equal [:list, [[:str, "a", 1], [:str, "b", 1]], 1], expr("qw(a b);")
  end

  def test_missing_close_paren_reports_line
    result = Ppism.parse("\n(1 + 2;")
    refute result.success?
    assert_equal 2, result.errors[0].line
    assert_kind_of Ppism::ParseError, result.errors[0]
  end

  def test_lexer_errors_are_reported_as_parse_errors
    result = Ppism.parse("1;\n\"abc")
    refute result.success?
    assert_equal 2, result.errors[0].line
  end

  def test_unknown_parser_strategy_is_rejected
    assert_raises(ArgumentError) { Ppism.parse("1;", parser: :yacc) }
  end
end

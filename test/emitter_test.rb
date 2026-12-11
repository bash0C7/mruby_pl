require_relative "test_helper"

class EmitterTest < Minitest::Test
  def ruby(src) = Ppism.to_ruby(src)

  def run_perl(src)
    out, = capture_io { Ppism.run(src) }
    out
  end

  def test_numeric_only_variables_emit_plain_ruby
    code = ruby("my $a = 1; my $b = $a + 2;")
    assert_includes code, "a + 2"
    refute_includes code, "Runtime.add"
  end

  # Integers carried through sub arguments and return values
  FIB = "sub fib { my $n = shift; return $n < 2 ? $n : fib($n - 1) + fib($n - 2); } print fib(10), \"\\n\";"

  def test_sub_called_only_with_integers_gets_integer_parameters_and_result
    code = ruby(FIB)
    assert_includes code, "n < 2"
    assert_includes code, "fib(n - 1)"
    assert_equal "55\n", run_perl(FIB)
  end

  def test_parameter_stays_generic_when_some_call_passes_a_non_integer
    code = ruby('sub inc { my $n = shift; return $n + 1; } print inc(1), inc("2x"), "\n";')
    assert_includes code, "Runtime.add(n, 1)"
  end

  def test_parameter_stays_generic_when_the_sub_uses_at_underscore_otherwise
    code = ruby('sub f { my $n = shift; my $m = $_[0]; return $n + 1; } print f(1, "a"), "\n";')
    assert_includes code, "Runtime.add(n, 1)"
  end

  def test_parameter_stays_generic_when_the_sub_is_taken_by_reference
    code = ruby('sub f { my $n = shift; return $n + 1; } my $r = \\&f; print f(1), $r->("x"), "\n";')
    assert_includes code, "Runtime.add(n, 1)"
  end

  def test_list_assignment_from_at_underscore_also_carries_integers
    code = ruby('sub add2 { my ($a, $b) = @_; return $a - 1; } print add2(1, 2) + 3, "\n";')
    assert_includes code, "a - 1"
    assert_includes code, "add2(1, 2) + 3"
  end

  # Integer arithmetic that can outgrow 64 bits
  def test_sum_of_two_integer_variables_goes_through_the_runtime
    code = ruby("my $x = 1; my $y = 2; my $z = $x + $y;")
    assert_includes code, "Runtime.add(x, y)"
  end

  def test_a_sum_of_two_integer_variables_is_not_an_integer_afterwards
    code = ruby('my $x = 1; my $y = $x + $x; my $z = $y + 1; print "$y\n";')
    assert_includes code, "Runtime.add(y, 1)"
    assert_includes code, "Runtime.str(y)"
  end

  def test_a_step_by_a_small_literal_stays_plain_ruby
    code = ruby("my $i = 0; $i = $i + 1; $i += 2; $i -= 3; $i++; my $j = $i - 1;")
    assert_includes code, "i = i + 1"
    assert_includes code, "i += 2"
    assert_includes code, "i -= 3"
    assert_includes code, "i += 1"
    assert_includes code, "j = i - 1"
  end

  def test_a_step_by_another_variable_goes_through_the_runtime
    code = ruby("my $s = 0; my $n = 5; $s += $n;")
    assert_includes code, "Runtime.add(s, n)"
  end

  def test_a_step_by_a_huge_literal_goes_through_the_runtime
    code = ruby("my $i = 0; $i = $i + 4000000000;")
    assert_includes code, "Runtime.add(i, 4000000000)"
  end

  def test_sub_with_a_non_integer_return_is_not_an_integer
    code = ruby('sub f { my $n = shift; return "x" if $n; return $n + 1; } print f(1) + 1, "\n";')
    assert_includes code, "Runtime.add(f(1), 1)"
  end

  def test_mixed_type_addition_uses_runtime
    assert_includes ruby('my $s = "3"; my $t = $s + 4;'), "Ppism::Runtime.add(s, 4)"
  end

  def test_negated_condition
    assert_equal "ok", run_perl(%q(print "ok" if !(1 == 2);))
    assert_equal "ok", run_perl(%q(print "ok" unless 0 && 1;))
  end

  def test_numeric_comparison_of_integers_is_plain_ruby
    code = ruby("my $i = 0; while ($i < 3) { $i++; }")
    assert_includes code, "while i < 3"
    assert_includes code, "i += 1"
  end

  def test_lines_are_preserved
    code = ruby("my $a = 1;\n\nprint $a;\n")
    assert_includes code.lines[2], "print"
  end

  def test_reserved_words_are_escaped
    assert_equal "1", run_perl("my $end = 1; sub then { 1 } print $end;")
  end

  def test_uppercase_variable_names_do_not_become_constants
    assert_equal "ok", run_perl('my $Name = "ok"; print $Name;')
  end

  def test_file_scope_my_used_in_sub_is_promoted_to_global
    src = "my $count = 0; sub inc { $count++ } inc(); inc(); print $count;"
    assert_includes ruby(src), "$count"
    assert_equal "2", run_perl(src)
  end

  def test_sub_can_be_called_before_its_definition
    assert_equal "hi", run_perl('greet(); sub greet { print "hi" }')
  end

  def test_inner_my_shadows_outer
    assert_equal "21", run_perl("my $x = 1; if (1) { my $x = 2; print $x; } print $x;")
  end

  def test_sub_args_and_shift
    assert_equal "42", run_perl("sub f { my $a = shift; return $a * 2; } print f(21);")
  end

  def test_list_assignment_from_args
    assert_equal "5", run_perl("sub add { my ($a, $b) = @_; return $a + $b } print add(2, 3);")
  end

  def test_or_returns_the_last_evaluated_value
    assert_equal "42", run_perl("my $z = 0; my $d = $z || 42; print $d;")
  end

  def test_comparison_used_as_value_is_perl_boolean
    assert_equal "1|", run_perl('print 2 > 1, "|", 1 > 2;')
  end

  def test_array_in_scalar_context_is_its_size
    assert_equal "3", run_perl("my @a = (1, 2, 3); my $n = @a; print $n;")
  end

  def test_cfor_next_still_runs_the_step
    assert_equal "023", run_perl("for (my $i = 0; $i < 4; $i++) { next if $i == 1; print $i; }")
  end

  def test_foreach_with_last
    assert_equal "12", run_perl("foreach my $x (1..5) { last if $x == 3; print $x; }")
  end

  def test_string_literals_are_escaped_for_ruby
    assert_equal "a\"b\#{c}\\d", run_perl(%q(print 'a"b#{c}\\\\d';))
  end

  def test_to_ruby_raises_parse_error
    assert_raises(Ppism::ParseError) { Ppism.to_ruby("(1") }
  end
end

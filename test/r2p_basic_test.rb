require_relative "r2p/helper"

# T1/T2: output, variables, arithmetic, interpolation and the type check.
class R2PBasicTest < Minitest::Test
  include R2PAssertions

  def test_puts_and_print
    assert_same_as_ruby('puts "hi"')
    assert_same_as_ruby('puts 42')
    assert_same_as_ruby('print "a", "b"; print "\n"')
    assert_same_as_ruby('puts "a", 1, "b"')
    assert_same_as_ruby('puts "ends\n"')
    assert_same_as_ruby('puts')
    assert_same_as_ruby('puts "tab\there", "q\"uote", "back\\\\slash", "$dollar @at"')
  end

  def test_puts_of_a_literal_is_a_plain_print
    assert_equal 'print "hi\n";', perl_body('puts "hi"')
    assert_equal 'print 42, "\n";', perl_body('puts 42')
  end

  def test_the_perl_starts_with_strict_and_warnings
    perl = Ppism::RubyToPerl.convert('puts 1')
    assert perl.start_with?("use strict;\nuse warnings;\n")
  end

  def test_variables_and_integer_arithmetic
    assert_same_as_ruby('x = 7; y = 3; puts x + y, x - y, x * y, x % y, x ** y, -x')
    assert_same_as_ruby('puts 7 / 2, -7 / 2, 7 / -2, 6 / 3, -7 % 3, 7 % -3')
    assert_same_as_ruby('x = 1; x += 4; x -= 1; x *= 3; x /= 5; puts x')
    assert_same_as_ruby('puts (1 + 2) * 3, 1 + 2 * 3, 2 ** 3 ** 2, (2 ** 3) ** 2, 10 - (4 - 1)')
  end

  def test_the_first_assignment_declares_the_variable
    assert_equal "my $x = 1;\nprint $x, \"\\n\";", perl_body("x = 1\nputs x")
  end

  def test_a_variable_first_set_inside_an_if_is_declared_before_it
    assert_same_as_ruby("if true\n  y = 2\nend\nputs y")
    assert_same_as_ruby("x = 0\nwhile x < 3\n  last = x\n  x += 1\nend\nputs last")
  end

  def test_floats_print_like_ruby
    assert_same_as_ruby('puts 7.0, 3.5, 0.1 + 0.2, 1e20, 1.5e-5, 100.0 / 3, 2.0 * 3, -0.5, 1e16, 1e15, 123456789.123')
    assert_same_as_ruby('x = 7 / 2.0; puts x; puts "x=#{x}"')
    assert_same_as_ruby('puts 1 + 1.5, 3 * 0.5, 2 ** 0.5, 10.0 / 4')
  end

  def test_strings
    assert_same_as_ruby('s = "ab"; t = s + "cd"; puts t, s * 3, "-" * 10')
    assert_same_as_ruby('s = "ab"; s += "c"; s << "d"; puts s')
  end

  def test_interpolation
    assert_same_as_ruby('n = 3; s = "x"; puts "n=#{n} s=#{s} sum=#{n + 1} f=#{n / 2.0} t=#{n > 2} nil=#{nil}!"')
    assert_same_as_ruby('a = 1; puts "#{a}a #{a}[0] #{a}::b #{a}->c #{a}{d}"')
  end

  def test_symbols_and_booleans_and_nil
    assert_same_as_ruby('puts :sym, true, false, nil; print true, nil, :s, "\n"')
    assert_same_as_ruby('t = 1 < 2; f = 1 > 2; puts t, f, "#{t}/#{f}"')
  end

  def test_multiple_assignment_and_swap
    assert_same_as_ruby('a, b = 1, 2; a, b = b, a; puts a, b')
  end

  def test_parallel_variables_named_like_perl_sort_globals_still_work
    assert_same_as_ruby('a = 3; b = 4; puts a * b')
  end

  def test_a_type_that_is_not_one_type_is_an_error
    assert_unsupported("x = 1\nx = \"a\"\nputs x + 1", /line 3/)
  end

  def test_unsupported_syntax_names_the_line
    assert_unsupported("puts 1\nmodule Foo\nend", /line 2.*module/i)
  end
end

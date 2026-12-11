require_relative "test_helper"

class RuntimeTest < Minitest::Test
  R = Ppism::Runtime

  def test_numification
    assert_equal 3, R.num("3abc")
    assert_equal 0, R.num("abc")
    assert_equal 2.5, R.num(" 2.5x")
    assert_equal 0, R.num(nil)
    assert_equal 1000.0, R.num("1e3")
    assert_equal(-4, R.num("-4"))
    assert_equal 7, R.num(7)
  end

  def test_stringification_of_numbers
    assert_equal "3", R.str(3)
    assert_equal "0.3", R.str(0.1 + 0.2)
    assert_equal "2.5", R.str(2.5)
    assert_equal "10", R.str(10.0)
    assert_equal "", R.str(nil)
    assert_equal "1e+21", R.str(1e21)
    assert_equal "abc", R.str("abc")
  end

  def test_stringification_of_arrays_joins_with_space_in_interpolation
    assert_equal "1 2 3", R.interp_array([1, 2, 3])
  end

  def test_truthiness_matches_perl
    ["", "0", 0, 0.0, nil].each { |v| refute R.truthy?(v), "#{v.inspect} should be false" }
    ["0.0", "00", " ", "a", -1, 1].each { |v| assert R.truthy?(v), "#{v.inspect} should be true" }
  end

  def test_division_is_real_but_prints_integers
    assert_equal "2.5", R.str(R.div(10, 4))
    assert_equal "5", R.str(R.div(10, 2))
  end

  def test_division_by_zero_dies_like_perl
    error = assert_raises(RuntimeError) { R.div(1, 0) }
    assert_match(/Illegal division by zero/, error.message)
  end

  def test_arithmetic_numifies_strings
    assert_equal 7, R.add("3", 4)
    assert_equal(-1, R.sub("3", 4))
    assert_equal 12, R.mul("3", "4")
    assert_equal 1024, R.pow(2, 10)
  end

  def test_modulo_follows_right_operand_sign
    assert_equal 2, R.mod(-7, 3)
    assert_equal(-2, R.mod(7, -3))
  end

  def test_concat_and_repeat
    assert_equal "12", R.concat(1, 2)
    assert_equal "ababab", R.repeat("ab", 3)
    assert_equal "", R.repeat("ab", -1)
  end

  def test_numeric_and_string_comparisons
    assert R.num_eq("10", 10.0)
    assert R.num_lt(2, "10")
    assert R.str_lt("10", "2")
    assert_equal(-1, R.num_cmp(1, 2))
    assert_equal 1, R.str_cmp("b", "a")
    assert R.str_eq(1, "1")
  end

  def test_bool_val_is_perl_true_or_empty_string
    assert_equal 1, R.bool_val(true)
    assert_equal "", R.bool_val(false)
  end

  def test_print_writes_stringified_items_without_separator
    out, = capture_io { assert_equal 1, R.print(1, "a", 2.5, nil) }
    assert_equal "1a2.5", out
  end

  def test_say_appends_newline
    out, = capture_io { R.say("x", 1) }
    assert_equal "x1\n", out
  end

  def test_join_stringifies
    assert_equal "1-2.5-a", R.join("-", 1, 2.5, "a")
  end

  def test_elem_negative_and_out_of_range
    a = [1, 2, 3]
    assert_equal 3, R.elem(a, -1)
    assert_nil R.elem(a, 5)
    assert_equal 2, R.elem(a, "1")
  end

  def test_set_elem_grows_array_with_undef
    a = [1]
    R.set_elem(a, 3, 9)
    assert_equal [1, nil, nil, 9], a
  end

  def test_flatten_list
    assert_equal [1, 2, 3, 4], R.flatten_list(1, [2, 3], 4)
  end

  def test_range_list_is_inclusive_and_numified
    assert_equal [1, 2, 3], R.range("1", 3)
    assert_equal [], R.range(3, 1)
  end

  def test_sort_is_string_sort
    assert_equal [1, 10, 2], R.sort([10, 2, 1])
  end
end

# picoruby has no bigint: an Integer result past 64 bits raises RangeError
# there, where Perl moves to a double.
class RuntimeWithoutBigintTest < Minitest::Test
  def test_overflowing_integer_arithmetic_becomes_float_on_mruby
    out, status = run_mruby_code(<<~RUBY)
      r = Ppism::Runtime
      p r.add(r.add(9223372036854775807, 9223372036854775807), 2) == 18446744073709551616.0
      p r.sub(-9223372036854775808, 1) == -9223372036854775808.0
      p r.mul(9223372036854775807, 3) == 27670116110564327424.0
    RUBY
    assert status.success?, out
    assert_equal ["true"] * 3, out.lines.map(&:chomp)
  end

  def test_sum_of_large_integer_literals_does_not_overflow_on_mruby
    out, status = run_mruby_code(<<~'RUBY')
      Ppism.run('print 9223372036854775807 + 1, "\n"; my $i = 9223372036854775806; $i++; $i++; print "$i\n";')
    RUBY
    assert status.success?, out
    assert_equal "9223372036854775808\n9223372036854775808\n", out
  end

  def test_integer_literals_past_iv_max_load_on_mruby
    out, status = run_mruby_code(<<~'RUBY')
      Ppism.run('print 18446744073709551615, " ", 9223372036854775808 - 1, " ", 18446744073709551616, " ", 0xFFFFFFFFFFFFFFFF + 0, " ", 184467440737095516150, "\n";')
    RUBY
    assert status.success?, out
    assert_equal "18446744073709551615 9223372036854775807 1.84467440737096e+19 18446744073709551615 1.84467440737096e+20\n", out
  end

  # Perl keeps a sum of two IVs in a UV while it fits in 64 unsigned bits.
  def test_overflowing_sum_stays_an_exact_unsigned_integer_on_mruby
    out, status = run_mruby_code(<<~RUBY)
      r = Ppism::Runtime
      max = 9223372036854775807
      puts r.str(r.add(max, 1))
      puts r.str(r.incr(max))
      puts r.str(r.add(r.add(max, max), 1))
      puts r.str(r.sub(r.add(max, 1), 1))
      puts r.str(r.add(r.add(max, max), 2))
      puts r.num(r.add(max, 1)) == 9223372036854775808.0
    RUBY
    assert status.success?, out
    assert_equal ["9223372036854775808", "9223372036854775808", "18446744073709551615",
                  "9223372036854775807", "1.84467440737096e+19", "true"], out.lines.map(&:chomp)
  end

  # PicoRuby's regexp engine has no \b (backspace), \a or \e inside a
  # character class; Perl means the control characters there.
  def test_pattern_control_escapes_in_a_class_become_hex
    assert_equal '([\x08\x07\x1b\n"])', Ppism::Runtime.portable_re_src('([\b\a\e\n"])')
  end

  def test_pattern_word_boundary_outside_a_class_is_kept
    assert_equal '\bfoo\b[\x08]', Ppism::Runtime.portable_re_src('\bfoo\b[\b]')
  end

  def test_pattern_escaped_bracket_does_not_open_a_class
    assert_equal '\[\b\][\]\x08]', Ppism::Runtime.portable_re_src('\[\b\][\]\b]')
  end
end

require_relative "r2p/helper"

# T8: methods on strings and numbers, and format.
class R2PStringTest < Minitest::Test
  include R2PAssertions

  def test_case_and_length
    assert_same_as_ruby('s = "Hello Perl"; puts s.length, s.size, s.upcase, s.downcase, "rUBY".capitalize, s.reverse, "".empty?, s.empty?')
  end

  def test_searching
    assert_same_as_ruby(<<~'RUBY')
      s = "kanagawa.pm"
      puts s.include?("gawa"), s.include?("x"), s.start_with?("kana"), s.end_with?(".pm"), s.end_with?("rb")
      dot = "."
      puts s.end_with?(dot + "pm"), s.start_with?("k.")
    RUBY
  end

  def test_strip_chomp_split_chars
    assert_same_as_ruby(<<~'RUBY')
      puts "[" + "  pad  ".strip + "]", "[" + "  pad".lstrip + "]", "[" + "pad  ".rstrip + "]", "line\n".chomp
      puts "a,b,,c".split(",").join("|"), " one  two three ".split.join("|"), "a b".split(" ").size
      puts "abc".chars.join("-"), "a.b.c".split(".").size
    RUBY
  end

  def test_conversions
    assert_same_as_ruby(<<~'RUBY')
      puts "42".to_i + 1, "12abc".to_i, "abc".to_i, "-7".to_i, "3.5".to_f * 2, 42.to_s + "!", 3.7.to_i, -3.7.to_i
      puts 3.7.round, 3.2.round, -2.5.round, 2.5.round, 3.7.floor, 3.2.ceil, -3.7.floor, 10.0.to_i
      puts "a".ord, 98.chr, "x".to_sym
    RUBY
  end

  def test_index_and_substring
    assert_same_as_ruby('s = "Perl"; puts s[0], s[-1], s[1, 2], s * 2')
  end

  def test_justify
    assert_same_as_ruby('puts "ab".ljust(5) + "|", "ab".rjust(5) + "|", "ab".center(6) + "|", 7.to_s.rjust(3, "0")')
  end

  def test_format_and_printf
    assert_same_as_ruby(<<~'RUBY')
      puts format("%05.2f|%d|%s|%x|%-4s|%3d%%", 3.14159, 42, "str", 255, "ab", 7)
      printf("%s and %s\n", 1.5, 2)
      s = sprintf("%.3f", 2.0 / 3)
      puts s
    RUBY
  end

  def test_math
    assert_same_as_ruby('puts Math.sqrt(16), Math.sqrt(2), 10.fdiv(4), 7.divmod(2).join(","), 2.between?(1, 3), [3, 9].max')
  end
end

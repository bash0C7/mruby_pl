require_relative "r2p/helper"

# T3: conditions, Ruby's truth and loops.
class R2PControlTest < Minitest::Test
  include R2PAssertions

  def test_comparisons_of_numbers_and_strings
    assert_same_as_ruby('puts 1 < 2, 2 <= 1, 3 == 3, 3 != 3, 1.5 > 1, 1 <=> 2')
    assert_same_as_ruby('puts "a" < "b", "b" == "b", "a" != "b", "b" <=> "a", "10" < "9"')
  end

  def test_logic
    assert_same_as_ruby('t = true; f = false; puts t && f, t || f, !t, (not f); x = (t and f); puts x')
  end

  def test_if_elsif_else_unless_and_ternary
    assert_same_as_ruby(<<~RUBY)
      n = 7
      if n > 10
        puts "big"
      elsif n > 5
        puts "medium"
      else
        puts "small"
      end
      unless n == 0
        puts "nonzero"
      else
        puts "zero"
      end
      puts n.odd? ? "odd" : "even"
      puts "seven" if n == 7
      puts "never" unless n == 7
    RUBY
  end

  def test_only_nil_and_false_are_false
    assert_same_as_ruby(<<~RUBY)
      z = 0
      e = ""
      puts "0 is true" if z
      puts "empty is true" if e
      n = nil
      puts "nil is false" unless n
      x = nil
      x = 3 if z
      puts x || 5
      y = nil
      puts y || 5
      y ||= 9
      puts y
    RUBY
  end

  def test_while_until_loop_break_next
    assert_same_as_ruby(<<~RUBY)
      i = 0
      while i < 5
        i += 1
        next if i == 2
        break if i == 4
        puts "while \#{i}"
      end
      until i == 0
        i -= 1
      end
      puts i
      j = 0
      loop do
        j += 1
        break if j > 3
      end
      puts j
      k = 1
      k *= 2 while k < 100
      puts k
      k -= 7 until k < 0
      puts k
    RUBY
  end

  def test_case_when
    assert_same_as_ruby(<<~RUBY)
      n = 0
      while n < 25
        case n
        when 1, 2
          puts "small"
        when 3..20
          puts "medium"
        when 21...23
          puts "almost"
        else
          puts "big"
        end
        n += 4
      end
      s = "pl"
      case s
      when "rb" then puts "Ruby"
      when "pl" then puts "Perl"
      end
      kind = case s
             when "pl" then "camel"
             else "gem"
             end
      puts kind
    RUBY
  end

  def test_if_as_a_value
    assert_same_as_ruby(<<~RUBY)
      n = 3
      size = if n > 2 then "big" else "small" end
      puts size
    RUBY
  end
end

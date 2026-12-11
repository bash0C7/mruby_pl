require_relative "r2p/helper"

# T5: arrays are references, so Ruby's sharing survives.
class R2PArrayTest < Minitest::Test
  include R2PAssertions

  def test_an_array_is_shared_like_in_ruby
    assert_same_as_ruby('a = [1, 2, 3]; b = a; b << 4; c = a.dup; c << 5; puts a.size, b.size, c.size')
  end

  def test_index_and_assignment
    assert_same_as_ruby('a = [10, 20, 30]; a[1] = 21; a[0] += 1; puts a[0], a[1], a[-1], a.first, a.last')
  end

  def test_push_pop_shift_unshift
    assert_same_as_ruby(<<~RUBY)
      a = [3, 1, 2]
      a.push(5)
      a << 6
      a.unshift(0)
      x = a.pop
      y = a.shift
      puts x, y, a.size, a.length, a.empty?, [].empty?
    RUBY
  end

  def test_join_sum_min_max_sort_reverse_include
    assert_same_as_ruby(<<~RUBY)
      a = [3, 1, 2, 10]
      puts a.join(","), a.join, a.sum, a.min, a.max, a.sort.join(" "), a.reverse.join(" ")
      puts a.include?(2), a.include?(7)
      w = ["pear", "apple", "fig"]
      puts w.sort.join(" "), w.min, w.max, w.include?("fig"), w.join(", ")
      puts [1.5, 2.0].join(" ")
      puts (a + [7, 8]).size, [1, 2, 2, 3, 1].uniq.join(",")
    RUBY
  end

  def test_each_and_each_with_index
    assert_same_as_ruby(<<~RUBY)
      langs = ["Ruby", "Perl"]
      langs.each do |l|
        puts "I like \#{l}"
      end
      langs.each_with_index do |l, i|
        puts "\#{i}: \#{l}"
      end
      total = 0
      [1, 2, 3].each { |n| total += n }
      puts total
      [1, 2, 3, 4].each do |n|
        next if n == 2
        break if n == 4
        puts n
      end
    RUBY
  end

  def test_map_select_reject_count_any_all
    assert_same_as_ruby(<<~RUBY)
      a = [1, 2, 3, 4, 5]
      puts a.map { |x| x * x }.join(" ")
      puts a.select { |x| x.even? }.join(" "), a.reject { |x| x.even? }.join(" ")
      puts a.count { |x| x > 2 }, a.count
      puts a.any? { |x| x > 4 }, a.all? { |x| x > 0 }, a.any? { |x| x > 5 }
      puts a.map { |x| "<\#{x}>" }.join
      squares = a.map do |x|
        y = x * 2
        y + 1
      end
      puts squares.join(",")
    RUBY
  end

  def test_puts_and_p_and_inspect
    assert_same_as_ruby(<<~RUBY)
      a = [1, 2, 3]
      puts a
      puts []
      p a
      p ["a", "b\\n", "q\\"x"]
      p [[1, 2], [3]]
      puts "a = \#{a}"
      p 1, "two", :three, nil, true, 2.5
      puts a.inspect
      words = ["x", "y"]
      puts words
      puts [1, 2], "after"
    RUBY
  end

  def test_nested_arrays
    assert_same_as_ruby(<<~RUBY)
      grid = [[1, 2], [3, 4]]
      grid[1][0] = 9
      grid.each do |row|
        puts row.join(" ")
      end
      puts grid[1][0], grid.size
    RUBY
  end

  def test_an_array_passed_to_a_method_is_the_same_array
    assert_same_as_ruby(<<~RUBY)
      def add_one(list)
        list << 1
        list.size
      end
      a = []
      add_one(a)
      puts add_one(a), a.size
    RUBY
  end
end

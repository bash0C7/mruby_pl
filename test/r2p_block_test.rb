require_relative "r2p/helper"

# Methods that take a block: the block becomes a code ref passed as the
# last argument, yield calls it.
class R2PBlockTest < Minitest::Test
  include R2PAssertions

  def test_yield_with_two_values
    assert_same_as_ruby(<<~RUBY)
      def each_pair_of(list)
        i = 0
        while i < list.size - 1
          yield list[i], list[i + 1]
          i += 1
        end
      end
      each_pair_of([1, 4, 9, 16]) { |a, b| puts "\#{a} -> \#{b}: +\#{b - a}" }
      each_pair_of([10, 30, 20]) do |a, b|
        puts a > b ? "down" : "up"
      end
    RUBY
  end

  def test_the_value_of_yield
    assert_same_as_ruby(<<~RUBY)
      def my_map(list)
        out = []
        list.each { |x| out << yield(x) }
        out
      end
      p my_map([1, 2, 3]) { |x| x * 10 }
      p my_map([7, 8]) { |x| x - 1 }
    RUBY
  end

  def test_block_given
    assert_same_as_ruby(<<~RUBY)
      def greet(name)
        if block_given?
          yield name
        else
          "Hello, \#{name}"
        end
      end
      puts greet("Ruby")
      puts greet("Perl") { |n| "Hi, \#{n}!" }
    RUBY
  end

  def test_an_explicit_block_parameter
    assert_same_as_ruby(<<~RUBY)
      def twice(&block)
        block.call(1)
        block.call(2)
      end
      twice { |n| puts "call \#{n}" }
    RUBY
  end

  def test_passing_the_block_on
    assert_same_as_ruby(<<~RUBY)
      def each_even(list, &block)
        list.select { |x| x.even? }.each(&block)
      end
      def visit(list, &blk)
        each_even(list, &blk)
      end
      visit([1, 2, 3, 4]) { |x| puts x }
    RUBY
  end

  def test_the_block_sees_and_changes_outer_variables
    assert_same_as_ruby(<<~RUBY)
      def repeat(n)
        i = 0
        while i < n
          yield i
          i += 1
        end
      end
      total = 0
      repeat(4) { |i| total += i }
      puts total
    RUBY
  end

  def test_next_in_a_block_gives_its_value
    assert_same_as_ruby(<<~RUBY)
      def collect(list)
        r = []
        list.each { |x| r << yield(x) }
        r
      end
      p collect([1, 2, 3, 4]) { |x|
        next 0 if x.odd?
        x * x
      }
    RUBY
  end

  def test_a_block_with_default_arguments
    assert_same_as_ruby(<<~RUBY)
      def times_from(n, start = 1)
        i = start
        while i <= n
          yield i
          i += 1
        end
      end
      times_from(3) { |i| print i, " " }
      puts
      times_from(5, 4) { |i| print i, " " }
      puts
    RUBY
  end

  def test_retry_around_a_yield
    assert_same_as_ruby(<<~RUBY)
      def with_retry(times)
        tries = 0
        begin
          tries += 1
          yield tries
        rescue ArgumentError => e
          puts "try \#{tries} failed: \#{e.message}"
          retry if tries < times
          "gave up"
        end
      end
      puts with_retry(3) { |t| raise ArgumentError, "nope" if t < 3; "ok on \#{t}" }
      puts with_retry(2) { |t| raise ArgumentError, "nope" }
    RUBY
  end

  def test_return_from_the_def_inside_an_each_that_yields
    assert_same_as_ruby(<<~RUBY)
      def find_first(list)
        list.each do |x|
          return x if yield(x)
        end
        nil
      end
      p find_first([1, 2, 3, 4]) { |x| x > 2 }
      p find_first([1, 2]) { |x| x > 2 }
    RUBY
  end

  def test_the_perl_passes_a_code_ref
    perl = perl_body("def f(x)\n  yield x\nend\nf(1) { |v| puts v }")
    assert_includes perl, "sub {"
    assert_includes perl, "$block->("
  end

  def test_break_in_a_yielded_block_is_unsupported
    assert_unsupported("def f\n  yield 1\nend\nf { |x|\n  break\n}", /line 5.*break/)
  end
end

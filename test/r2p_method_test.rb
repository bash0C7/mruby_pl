require_relative "r2p/helper"

# T4: top-level defs and calls.
class R2PMethodTest < Minitest::Test
  include R2PAssertions

  def test_arguments_and_the_last_value_is_returned
    assert_same_as_ruby(<<~RUBY)
      def add(a, b)
        a + b
      end
      def greet(name)
        "Hello, \#{name}!"
      end
      puts add(2, 3), greet("Perl")
    RUBY
  end

  def test_the_sub_unpacks_at_underscore
    perl = perl_body("def add(a, b)\n  a + b\nend\nputs add(1, 2)")
    assert_includes perl, "sub add {\n    my ($a, $b) = @_;\n    return $a + $b;\n}"
  end

  def test_recursion
    assert_same_as_ruby(<<~RUBY)
      def fib(n)
        return n if n < 2
        fib(n - 1) + fib(n - 2)
      end
      def fact(n) = n <= 1 ? 1 : n * fact(n - 1)
      puts fib(20), fact(10)
    RUBY
  end

  def test_an_if_at_the_end_returns_from_each_branch
    assert_same_as_ruby(<<~RUBY)
      def sign(n)
        if n > 0
          "plus"
        elsif n < 0
          "minus"
        else
          "zero"
        end
      end
      puts sign(3), sign(-2), sign(0)
    RUBY
  end

  def test_a_method_that_only_prints_returns_nothing
    assert_same_as_ruby(<<~RUBY)
      def hello(who)
        puts "hello \#{who}"
      end
      hello("a")
      hello("b")
    RUBY
  end

  def test_early_return_and_a_loop
    assert_same_as_ruby(<<~RUBY)
      def first_square_over(limit)
        i = 1
        while true
          return i if i * i > limit
          i += 1
        end
      end
      puts first_square_over(50)
    RUBY
  end

  def test_default_arguments
    assert_same_as_ruby(<<~RUBY)
      def repeat(s, n = 2, sep = "-")
        (s + sep) * n
      end
      puts repeat("ab"), repeat("ab", 3), repeat("ab", 1, "+")
    RUBY
  end

  def test_names_with_question_marks_and_perl_builtins
    assert_same_as_ruby(<<~RUBY)
      def small?(n)
        n < 10
      end
      def length(s)
        s.size
      end
      puts small?(3), small?(30), length("abc")
    RUBY
  end

  def test_a_def_called_before_it_is_defined
    assert_same_as_ruby(<<~RUBY)
      def twice(x)
        double(x) + double(x)
      end
      def double(x)
        x * 2
      end
      puts twice(5)
    RUBY
  end

  def test_a_method_nobody_calls_cannot_be_typed
    assert_unsupported("def f(x)\n  x + 1\nend\nputs 1", /line 2.*unknown/)
  end
end

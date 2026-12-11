require_relative "r2p/helper"

# raise / begin-rescue-else-ensure: Perl's die with an exception object and
# eval { ...; 1 }.
class R2PExceptionTest < Minitest::Test
  include R2PAssertions

  def test_raise_a_message_and_rescue_it
    assert_same_as_ruby(<<~RUBY)
      begin
        puts "before"
        raise "boom"
        puts "never"
      rescue => e
        puts "rescued: \#{e.message}"
      end
      puts "after"
    RUBY
  end

  def test_rescue_by_class_in_order
    assert_same_as_ruby(<<~RUBY)
      def check(n)
        raise ArgumentError, "negative: \#{n}" if n < 0
        raise "zero" if n == 0
        n * 2
      end
      [3, -1, 0].each do |n|
        begin
          puts check(n)
        rescue ArgumentError => e
          puts "argument error: \#{e.message}"
        rescue RuntimeError => e
          puts "runtime error: \#{e.message}"
        end
      end
    RUBY
  end

  def test_a_custom_error_class
    assert_same_as_ruby(<<~RUBY)
      class ValidationError < StandardError
      end
      class EmptyNameError < ValidationError
      end
      def validate(name)
        raise EmptyNameError, "name is empty" if name.empty?
        raise ValidationError, "name too long" if name.size > 5
        name
      end
      ["bob", "", "alexander"].each do |name|
        begin
          puts "ok: \#{validate(name)}"
        rescue EmptyNameError => e
          puts "empty: \#{e.message}"
        rescue ValidationError => e
          puts "invalid: \#{e.message} (\#{e.class})"
        end
      end
    RUBY
  end

  def test_a_class_with_no_message_uses_its_name
    assert_same_as_ruby(<<~RUBY)
      class Oops < StandardError; end
      begin
        raise Oops
      rescue Oops => e
        puts e.message
      end
      begin
        raise ArgumentError
      rescue => e
        puts e.message, e.class
      end
    RUBY
  end

  def test_raise_with_new_and_reraise
    assert_same_as_ruby(<<~RUBY)
      class AppError < StandardError; end
      def inner
        raise AppError.new("from inner")
      end
      def outer
        begin
          inner
        rescue AppError => e
          puts "outer saw: \#{e.message}"
          raise
        end
      end
      begin
        outer
      rescue => e
        puts "top saw: \#{e.message}"
      end
    RUBY
  end

  def test_else_and_ensure
    assert_same_as_ruby(<<~RUBY)
      def try(n)
        begin
          raise "odd" if n.odd?
          puts "even \#{n}"
        rescue => e
          puts "rescued \#{e.message}"
        else
          puts "no error"
        ensure
          puts "ensure \#{n}"
        end
      end
      try(1)
      try(2)
    RUBY
  end

  def test_ensure_runs_when_the_error_goes_up
    assert_same_as_ruby(<<~RUBY)
      def risky
        begin
          raise "deep"
        ensure
          puts "cleanup"
        end
      end
      begin
        risky
      rescue => e
        puts "caught \#{e.message}"
      end
    RUBY
  end

  def test_method_level_rescue_gives_the_value
    assert_same_as_ruby(<<~RUBY)
      def safe_div(a, b)
        a / b
      rescue ZeroDivisionError => e
        puts "error: \#{e.message}"
        0
      end
      puts safe_div(10, 3)
      puts safe_div(1, 0)
    RUBY
  end

  def test_method_level_rescue_and_ensure
    assert_same_as_ruby(<<~RUBY)
      def parse(s)
        raise ArgumentError, "not a number: \#{s}" unless s.to_i.to_s == s
        s.to_i
      end
      def total(list)
        sum = 0
        list.each { |s| sum += parse(s) }
        sum
      rescue ArgumentError => e
        puts e.message
        -1
      ensure
        puts "checked \#{list.size}"
      end
      puts total(["1", "2", "3"])
      puts total(["1", "x"])
    RUBY
  end

  def test_begin_as_a_value
    assert_same_as_ruby(<<~RUBY)
      def half(n)
        raise ArgumentError, "odd" if n.odd?
        n / 2
      end
      a = begin
        half(4)
      rescue ArgumentError
        -1
      end
      b = begin
        half(5)
      rescue ArgumentError
        -1
      end
      puts a, b
    RUBY
  end

  def test_rescue_modifier
    assert_same_as_ruby(<<~RUBY)
      def must_be_positive(n)
        raise ArgumentError, "bad" if n <= 0
        n
      end
      x = must_be_positive(5) rescue 0
      y = must_be_positive(-5) rescue 0
      puts x, y
    RUBY
  end

  def test_retry
    assert_same_as_ruby(<<~RUBY)
      attempts = 0
      begin
        attempts += 1
        raise "flaky" if attempts < 3
        puts "ok after \#{attempts}"
      rescue
        puts "retrying \#{attempts}"
        retry
      end
    RUBY
  end

  def test_a_custom_initialize_and_message
    assert_same_as_ruby(<<~RUBY)
      class HttpError < StandardError
        attr_reader :status
        def initialize(status)
          @status = status
          super("HTTP \#{status}")
        end
      end
      begin
        raise HttpError.new(404)
      rescue HttpError => e
        puts e.message, e.status
      end
    RUBY
  end

  def test_errors_from_perl_arithmetic_are_ruby_errors
    assert_same_as_ruby(<<~RUBY)
      begin
        puts 1 / 0
      rescue ZeroDivisionError => e
        puts "\#{e.class}: \#{e.message}"
      end
    RUBY
  end

  def test_modulo_by_zero_is_a_zero_division_error
    assert_same_as_ruby(<<~RUBY)
      begin
        puts 7 % 0
      rescue ZeroDivisionError => e
        puts e.message
      end
    RUBY
  end

  def test_an_exception_object_without_raise
    assert_same_as_ruby(<<~RUBY)
      err = ArgumentError.new("boom")
      puts err.message, err.class
      puts err.is_a?(StandardError), err.class == ArgumentError
    RUBY
  end

  def test_rescue_modifier_as_a_statement
    assert_same_as_ruby(<<~RUBY)
      def check(n)
        raise ArgumentError, "bad \#{n}" if n > 2
        puts "fine \#{n}"
      end
      check(1) rescue puts("rescued")
      check(5) rescue puts("rescued")
      check(9) rescue nil
    RUBY
  end

  def test_the_rescued_variable_is_nil_when_nothing_was_raised
    assert_same_as_ruby(<<~RUBY)
      begin
        puts "fine"
      rescue => e
        puts "no"
      end
      puts e.nil?
      puts "e=\#{e}"
    RUBY
  end

  def test_the_perl_dies_with_an_object
    perl = perl_body("begin\n  raise ArgumentError, \"x\"\nrescue => e\n  puts e.message\nend")
    assert_includes perl, 'die ArgumentError->new("x");'
    assert_includes perl, "eval {"
  end

  def test_return_inside_begin_is_unsupported
    assert_unsupported("def f\n  begin\n    return 1\n  rescue\n    2\n  end\nend\nputs f", /line 3.*return/)
  end

  def test_rescue_of_an_unknown_class_is_unsupported
    assert_unsupported("begin\n  puts 1\nrescue NoSuchError\n  puts 2\nend", /line 3.*NoSuchError/)
  end
end

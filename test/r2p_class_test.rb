require_relative "r2p/helper"

# Simple classes: a Perl package per class, objects are blessed hashrefs.
class R2PClassTest < Minitest::Test
  include R2PAssertions

  def test_initialize_attr_reader_and_to_s
    assert_same_as_ruby(<<~RUBY)
      class Point
        attr_reader :x, :y
        def initialize(x, y)
          @x = x
          @y = y
        end
        def to_s
          "(\#{@x}, \#{@y})"
        end
      end
      pt = Point.new(3, 4)
      puts pt.x, pt.y
      puts pt
      puts "point: \#{pt}"
    RUBY
  end

  def test_methods_with_and_without_parens_and_self
    assert_same_as_ruby(<<~RUBY)
      class Point
        attr_reader :x, :y
        def initialize(x, y)
          @x = x
          @y = y
        end
        def +(other)
          Point.new(x + other.x, y + other.y)
        end
        def ==(other)
          x == other.x && y == other.y
        end
        def scale(k)
          Point.new(@x * k, @y * k)
        end
        def double
          self.scale(2)
        end
        def to_s = "(\#{x}, \#{y})"
      end
      a = Point.new(1, 2)
      b = Point.new(3, 4)
      puts a + b
      puts a.scale(3)
      puts a.double
      puts a == Point.new(1, 2), a == b, a != b
    RUBY
  end

  def test_attr_accessor_and_attr_writer
    assert_same_as_ruby(<<~RUBY)
      class Counter
        attr_accessor :count
        attr_writer :step
        def initialize
          @count = 0
          @step = 1
        end
        def tick
          @count += @step
          self
        end
      end
      c = Counter.new
      c.tick.tick
      puts c.count
      c.step = 10
      c.tick
      puts c.count
      c.count = 100
      puts c.count
    RUBY
  end

  def test_class_methods
    assert_same_as_ruby(<<~RUBY)
      class Temperature
        attr_reader :celsius
        def initialize(celsius)
          @celsius = celsius
        end
        def self.from_fahrenheit(f)
          new((f - 32) * 5 / 9)
        end
        def self.freezing
          Temperature.new(0)
        end
        def fahrenheit
          celsius * 9 / 5 + 32
        end
      end
      t = Temperature.from_fahrenheit(212)
      puts t.celsius, t.fahrenheit
      puts Temperature.freezing.fahrenheit
    RUBY
  end

  def test_inheritance_and_super
    assert_same_as_ruby(<<~RUBY)
      class Animal
        attr_reader :name
        def initialize(name)
          @name = name
        end
        def speak
          "..."
        end
        def to_s
          "\#{name} says \#{speak}"
        end
      end
      class Dog < Animal
        def initialize(name, breed)
          super(name)
          @breed = breed
        end
        def speak
          "Woof"
        end
        def to_s
          super + " (\#{@breed})"
        end
      end
      class Cat < Animal
        def speak = "Meow"
      end
      animals = [Dog.new("Rex", "terrier"), Cat.new("Tama"), Animal.new("Thing")]
      animals.each { |a| puts a }
      puts animals.map { |a| a.name }.join(", ")
    RUBY
  end

  def test_zsuper_passes_the_same_arguments
    assert_same_as_ruby(<<~RUBY)
      class Base
        def describe(label)
          "base \#{label}"
        end
      end
      class Child < Base
        def describe(label)
          "child, " + super
        end
      end
      puts Child.new.describe("x")
    RUBY
  end

  def test_objects_in_collections_and_ivars_holding_arrays
    assert_same_as_ruby(<<~RUBY)
      class Stack
        def initialize
          @items = []
        end
        def push(x)
          @items << x
          self
        end
        def pop
          @items.pop
        end
        def size
          @items.size
        end
        def empty?
          @items.empty?
        end
      end
      s = Stack.new
      s.push(1).push(2).push(3)
      puts s.size
      puts s.pop until s.empty?
      puts s.empty?
    RUBY
  end

  def test_a_class_method_calling_a_top_level_method
    assert_same_as_ruby(<<~RUBY)
      def shout(s)
        s.upcase + "!"
      end
      class Greeter
        def initialize(who)
          @who = who
        end
        def greet
          shout("hello \#{@who}")
        end
      end
      puts Greeter.new("perl").greet
    RUBY
  end

  def test_an_instance_method_taking_a_block
    assert_same_as_ruby(<<~RUBY)
      class NumberList
        def initialize(nums)
          @nums = nums
        end
        def each_doubled
          @nums.each { |n| yield n * 2 }
        end
      end
      NumberList.new([1, 2, 3]).each_doubled { |d| puts d }
    RUBY
  end

  def test_op_assign_through_an_accessor_and_private
    assert_same_as_ruby(<<~RUBY)
      class Account
        attr_accessor :balance, :owner
        def initialize(owner)
          @owner = owner
          @balance = 0
        end
        def deposit(n)
          self.balance += n
          log("deposit \#{n}")
        end
        private
        def log(s)
          puts "\#{owner}: \#{s}"
        end
      end
      a = Account.new("alice")
      a.deposit(10)
      a.balance -= 3
      a.owner += "!"
      a.deposit(1)
      puts a.balance
    RUBY
  end

  def test_self_class_and_a_default_argument_to_initialize
    assert_same_as_ruby(<<~RUBY)
      class Box
        def initialize(v = 5)
          @v = v
        end
        def to_s = "\#{self.class}(\#{@v})"
        def big? = @v > 3
      end
      puts Box.new, Box.new(1)
      puts Box.new.big?, Box.new(1).is_a?(Box)
    RUBY
  end

  def test_a_linked_list_that_yields
    assert_same_as_ruby(<<~RUBY)
      class Node
        attr_accessor :value, :next_node
        def initialize(value, next_node = nil)
          @value = value
          @next_node = next_node
        end
      end
      class LinkedList
        def initialize
          @head = nil
        end
        def push(v)
          @head = Node.new(v, @head)
          self
        end
        def each
          n = @head
          while n
            yield n.value
            n = n.next_node
          end
        end
        def to_a
          out = []
          each { |v| out << v }
          out
        end
      end
      list = LinkedList.new.push(1).push(2).push(3)
      list.each { |v| print v, " " }
      puts
      p list.to_a
    RUBY
  end

  def test_the_perl_is_a_package_with_bless
    perl = perl_body("class P\n  def initialize(v)\n    @v = v\n  end\n  def v = @v\nend\nputs P.new(1).v")
    assert_includes perl, "package P {"
    assert_includes perl, "bless {}, $class"
    assert_includes perl, "$self->{v} = $v;"
    assert_includes perl, "P->new(1)->v"
  end

  def test_printing_an_object_without_to_s_is_unsupported
    assert_unsupported("class P\nend\nputs P.new", /line 3/)
  end

  def test_objects_where_perl_would_compare_references_are_unsupported
    point = "class P\n  attr_reader :n\n  def initialize(n)\n    @n = n\n  end\nend\n"
    assert_unsupported(point + "puts [P.new(1)].include?(P.new(1))", /line 7.*include\?/)
    assert_unsupported(point + "p [P.new(2), P.new(1)].sort.size", /line 7.*sort/)
    assert_unsupported(point + "h = {P.new(1) => 1}\nputs h.size", /line 7.*hash keys/)
    assert_unsupported(point + "p P.new(1)", /line 7.*inspect/)
  end

  def test_a_class_used_before_its_statement_is_unsupported
    assert_unsupported("x = P.new\nclass P\nend", /line 1.*before/)
  end

  def test_to_s_that_is_not_a_string_is_unsupported
    assert_unsupported("class Q\n  def to_s = 5\nend\nputs Q.new", /line 4.*String/)
  end

  def test_reopening_a_class_is_unsupported
    assert_unsupported("class P\nend\nclass P\nend", /line 3.*P/)
  end
end

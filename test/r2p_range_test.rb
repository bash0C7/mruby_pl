require_relative "r2p/helper"

# T6: ranges and counted loops.
class R2PRangeTest < Minitest::Test
  include R2PAssertions

  def test_range_each
    assert_same_as_ruby('(1..3).each { |i| puts i }; (1...3).each { |i| puts "x#{i}" }; n = 4; (2..n).each { |i| print i }; puts')
  end

  def test_range_each_is_a_perl_range
    assert_equal "for my $i (1 .. 3) {\n    print $i, \"\\n\";\n}", perl_body("(1..3).each do |i|\n  puts i\nend")
  end

  def test_times_upto_downto_step
    assert_same_as_ruby(<<~RUBY)
      3.times { |i| puts "t\#{i}" }
      3.times { puts "hi" }
      1.upto(3) { |i| print i, " " }
      puts
      3.downto(1) { |i| print i, " " }
      puts
      1.step(10, 3) { |i| print i, " " }
      puts
      n = 2
      n.times do |i|
        next if i == 0
        puts "second"
      end
    RUBY
  end

  def test_range_methods
    assert_same_as_ruby(<<~RUBY)
      puts (1..5).to_a.join(","), (1..10).sum, (1...4).map { |x| x * 10 }.join(" ")
      puts (1..10).select { |x| x % 3 == 0 }.join(" "), (1..4).reduce(:+), (1..5).inject(:*)
      puts (1..5).inject { |s, x| s * x }, (1..3).inject(10) { |s, x| s + x }
      n = 3
      puts (1..n).to_a.reverse.join(" "), [3, 4].reduce(:+)
    RUBY
  end

  def test_symbol_to_proc_is_reported
    assert_unsupported("puts (1..4).map(&:to_s).join", /line 1/)
  end
end

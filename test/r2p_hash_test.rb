require_relative "r2p/helper"

# T7: hashes keep Ruby's insertion order.
class R2PHashTest < Minitest::Test
  include R2PAssertions

  def test_insertion_order_survives
    assert_same_as_ruby(<<~RUBY)
      h = {"zebra" => 1, "apple" => 2, "mango" => 3}
      h["kiwi"] = 4
      h.each do |k, v|
        puts "\#{k}=\#{v}"
      end
      puts h.keys.join(","), h.values.join(",")
      h.delete("apple")
      h["apple"] = 5
      puts h.keys.join(",")
    RUBY
  end

  def test_lookup_and_queries
    assert_same_as_ruby(<<~RUBY)
      ages = {alice: 30, bob: 25}
      puts ages[:alice], ages.size, ages.length, ages.key?(:bob), ages.include?(:carol), ages.empty?, {}.empty?
      ages[:bob] += 1
      puts ages[:bob]
      x = ages[:carol]
      puts x.nil?, ages.fetch(:alice, 0), ages.fetch(:zed, 0)
    RUBY
  end

  def test_counting_with_a_default
    assert_same_as_ruby(<<~RUBY)
      counts = Hash.new(0)
      "the cat and the hat and the bat".split.each do |w|
        counts[w] += 1
      end
      counts.each { |w, n| puts "\#{w}: \#{n}" }
      puts counts["dog"]
    RUBY
  end

  def test_puts_and_p_of_a_hash
    assert_same_as_ruby(<<~RUBY)
      h = {"a" => 1, "b" => 2}
      p h
      puts h
      puts "h=\#{h}"
      p({x: "y", z: "w"})
      p({})
    RUBY
  end

  def test_hash_of_arrays
    assert_same_as_ruby(<<~RUBY)
      groups = {}
      [1, 2, 3, 4, 5].each do |n|
        key = n.even? ? "even" : "odd"
        groups[key] ||= []
        groups[key] << n
      end
      groups.each { |k, list| puts "\#{k}: \#{list.join(" ")}" }
    RUBY
  end

  def test_each_with_index_on_a_hash_is_reported
    assert_unsupported("h = {1 => 2}\nh.each_with_index { |kv, i| p i }", /line 2/)
  end
end

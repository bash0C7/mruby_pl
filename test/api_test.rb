require_relative "test_helper"

class ApiTest < Minitest::Test
  def test_strategies_are_listed_in_a_fixed_order
    assert_equal [:descent, :racc, :lrama], Ppism::STRATEGIES
  end

  def test_available_strategies_always_include_descent
    assert_includes Ppism.available_parsers, :descent
  end

  def test_unavailable_strategy_raises_not_implemented
    skip "racc is available" if Ppism.available_parsers.include?(:racc)
    assert_raises(NotImplementedError) { Ppism.parse("1;", parser: :racc) }
  end
end

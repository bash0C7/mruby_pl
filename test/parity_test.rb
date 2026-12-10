require_relative "test_helper"
load File.expand_path("parity/corpus.rb", __dir__)

# Every strategy loaded into CRuby must give the tree :descent gives.
# The Lrama strategy is C and only exists in mruby: see MrubyParityTest.
class ParityTest < Minitest::Test
  FIXTURES = Dir[File.expand_path("fixtures/*.pl", __dir__)].sort

  def self.sources
    PARITY_SOURCES.map { |s| [s.inspect, s] } +
      FIXTURES.map { |f| [File.basename(f), File.read(f)] } +
      parity_probe_sources(__dir__)
  end

  def test_corpus_is_accepted_by_descent
    self.class.sources.each do |label, src|
      assert Ppism.parse(src).success?, "descent rejected #{label}"
    end
  end

  (Ppism::STRATEGIES - [:descent]).each do |strategy|
    define_method("test_#{strategy}_gives_descent_trees") do
      skip "#{strategy} is not loaded in CRuby" unless Ppism.available_parsers.include?(strategy)
      self.class.sources.each do |label, src|
        expected = Ppism.parse(src).value
        actual = Ppism.parse(src, parser: strategy)
        assert actual.success?, "#{strategy} rejected #{label}: #{actual.errors.map(&:message).join(", ")}"
        assert_equal expected, actual.value, "#{strategy} tree differs for #{label}"
      end
    end

    define_method("test_#{strategy}_rejects_what_descent_rejects") do
      skip "#{strategy} is not loaded in CRuby" unless Ppism.available_parsers.include?(strategy)
      PARITY_ERRORS.each do |src|
        refute Ppism.parse(src, parser: strategy).success?, "#{strategy} accepted #{src.inspect}"
      end
    end
  end
end

class MrubyParityTest < Minitest::Test
  def test_every_strategy_built_into_mruby_gives_descent_trees
    out, status = run_mruby(File.expand_path("mruby/parity.rb", __dir__), File.expand_path(".", __dir__))
    assert status.success?, out
    assert_match(/^parity: ok/, out)
  end
end

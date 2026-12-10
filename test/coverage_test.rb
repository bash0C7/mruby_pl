require_relative "test_helper"
require_relative "coverage/coverage"

# Every probe that passed when `picorake coverage` last ran must still pass:
# coverage only goes up.
class CoverageTest < Minitest::Test
  def test_no_probe_in_the_baseline_regressed
    baseline = File.readlines(File.expand_path("coverage/baseline.txt", __dir__), chomp: true)
    passing = Coverage.passing_names(Coverage.run)
    assert_empty baseline - passing, "probes that passed before and fail now"
  end
end

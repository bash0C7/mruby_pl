require_relative "r2p/helper"

# T10: Perl -> Ruby (ppism) -> Perl again must print what the first Perl
# printed. The Ruby that ppism writes carries Perl's meaning in its
# Ppism::Runtime calls, which the converter turns back into Perl.
class R2PRoundTripTest < Minitest::Test
  include R2PAssertions

  # Fixtures that do not come back yet, with the reason.
  SKIP = {}.freeze

  def assert_round_trip(pl_src, label)
    expected, err, status = Open3.capture3(PERL, "-", stdin_data: pl_src)
    raise "perl failed on #{label}: #{err}" unless status.success?
    ruby = Ppism.to_ruby(pl_src)
    perl = Ppism::RubyToPerl.convert(ruby)
    out, err, = perl_run(perl)
    assert_equal "", err, "#{label}: perl warned\n--- ruby\n#{ruby}\n--- perl\n#{perl}"
    assert_equal expected, out, "#{label}\n--- ruby\n#{ruby}\n--- perl\n#{perl}"
  end

  Dir[File.expand_path("fixtures/*.pl", __dir__)].sort.each do |path|
    name = File.basename(path, ".pl")
    define_method("test_round_trip_#{name}") do
      skip SKIP[name] if SKIP.key?(name)
      assert_round_trip(File.read(path), name)
    end
  end
end

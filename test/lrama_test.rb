require_relative "test_helper"

# The Lrama strategy is C, so it lives only in mruby; test/mruby/lrama.rb
# checks what the parity corpus cannot: GC safety and how errors surface.
class MrubyLramaTest < Minitest::Test
  def test_lrama_survives_gc_and_raises_parse_errors
    out, status = run_mruby(File.expand_path("mruby/lrama.rb", __dir__), File.expand_path(".", __dir__))
    assert status.success?, out
    assert_match(/^lrama: ok/, out)
  end
end

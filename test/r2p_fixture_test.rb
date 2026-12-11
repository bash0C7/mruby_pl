require_relative "r2p/helper"

# T9: the demo programs, each compared with what ruby prints.
class R2PFixtureTest < Minitest::Test
  include R2PAssertions

  Dir[File.expand_path("r2p/fixtures/*.rb", __dir__)].sort.each do |path|
    define_method("test_#{File.basename(path, ".rb")}") do
      assert_same_as_ruby(File.read(path))
    end
  end
end

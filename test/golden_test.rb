require_relative "test_helper"

# The answer key is the real perl: every fixture must print exactly what
# /usr/bin/perl prints, on CRuby and on the mruby VM.
class GoldenTest < Minitest::Test
  PERL = "/usr/bin/perl"
  FIXTURES = Dir[File.expand_path("fixtures/*.pl", __dir__)].sort

  def self.perl_output(path)
    out, err, status = Open3.capture3(PERL, path)
    raise "perl failed on #{path}: #{err}" unless status.success?
    raise "perl warned on #{path}: #{err}" unless err.empty?
    out
  end

  FIXTURES.each do |path|
    name = File.basename(path, ".pl")

    define_method("test_cruby_#{name}") do
      out, = capture_io { Ppism.run(File.read(path)) }
      assert_equal self.class.perl_output(path), out
    end

    define_method("test_mruby_#{name}") do
      out, status = run_mruby(File.expand_path("mruby/run_fixture.rb", __dir__), path)
      assert status.success?, out
      assert_equal self.class.perl_output(path), out
    end
  end
end

require_relative "test_helper"

# lib/ppism.rb's require_relative lines are the one list of the Ruby files:
# CRuby requires them, and picoruby-ppism/mrbgem.rake compiles them for
# PicoRuby, which has no require.
class LayoutTest < Minitest::Test
  LIB = File.expand_path("../lib", __dir__)

  def required
    File.read(File.join(LIB, "ppism.rb")).scan(/^\s*require_relative "ppism\/([\w\/]+)"/).flatten
  end

  def test_every_file_of_the_perl_side_is_required_by_lib_ppism_rb
    files = Dir[File.join(LIB, "ppism", "**", "*.rb")]
            .map { |f| f.delete_prefix("#{LIB}/ppism/").delete_suffix(".rb") }
            .reject { |f| f.start_with?("ruby_to_perl") }
    assert_equal files.sort, required.sort
  end

  def test_the_racc_runtime_comes_before_the_parser_that_inherits_from_it
    assert_operator required.index("racc_runtime"), :<, required.index("racc_parser")
  end

  def test_each_file_is_named_after_what_it_defines
    { "errors" => /class ParseError/, "parse_result" => /class ParseResult/,
      "emitter" => /class Emitter/, "resolver" => /class Resolver/,
      "int_inference" => /class IntInference/ }.each do |file, defines|
      assert_match defines, File.read(File.join(LIB, "ppism", "#{file}.rb")), file
    end
  end
end

# On PicoRuby, mruby-ppism-r2p compiles this file and then the files it
# requires below, in that order, and mruby-prism-ast stands in for prism.
require "prism" unless RUBY_ENGINE == "mruby"

module Ppism
  # Ruby (a subset) -> Perl source. It walks prism's tree: CRuby's prism gem,
  # or on PicoRuby the same tree from mruby-prism-ast.
  module RubyToPerl
    # Not ::Prism on mruby: mruby-prism-ast keeps out of that name (PicoRuby's
    # picoruby-prism owns it), so each Prism::… in this module finds this first.
    Prism = RUBY_ENGINE == "mruby" ? ::PrismAST : ::Prism

    class Unsupported < StandardError
      def initialize(message, node = nil)
        line = node && node.location.start_line
        super(line ? "line #{line}: #{message}" : message)
      end
    end

    def self.convert(src)
      result = Prism.parse(src)
      unless result.success?
        err = result.errors[0]
        raise Unsupported.new("syntax error: #{err.message}", err)
      end
      types = Types.new(result.value)
      types.infer
      Emitter.new(result.value, types, src).emit
    end

    # The REPL front: the Perl first, then what the Ruby itself prints and
    # whether the Perl, run back through ppism, prints the same. The output
    # comes last so the UI can take it to the end. Problems are printed, not
    # raised, because the caller is a UI that shows only output.
    def self.demo(src)
      begin
        perl = convert(src)
      rescue Unsupported => e
        puts "not converted: #{e.message}"
        return
      rescue => e
        # RangeError from mruby-prism-ast for an integer past 64 bits
        # (no Bignum on PicoRuby), or a tree the converter did not expect.
        puts "not converted: #{e.class}: #{e.message}"
        return
      end
      puts "# Perl (ruby_to_perl)"
      print perl
      puts "# Output"
      out = Sandbox.run(src)
      print out
      puts unless out.empty? || out.end_with?("\n")
      puts round_trip(perl, out)
    end

    # The device has no perl, but ppism runs Perl: the Perl turned back into
    # Ruby and run must print what the Ruby printed.
    def self.round_trip(perl, out)
      back = Ppism.capture(perl)
      return "round trip (Perl -> ppism -> Ruby): OK" if back == out
      "round trip (Perl -> ppism -> Ruby): DIFFERENT\n#{back}"
    rescue => e
      "round trip (Perl -> ppism -> Ruby): ppism could not run the Perl (#{e.class}: #{e.message})"
    end
  end
end

unless RUBY_ENGINE == "mruby"
  require_relative "../ppism"
  require_relative "ruby_to_perl/type"
  require_relative "ruby_to_perl/shapes"
  require_relative "ruby_to_perl/types"
  require_relative "ruby_to_perl/types_classes"
  require_relative "ruby_to_perl/prelude"
  require_relative "ruby_to_perl/emitter"
  require_relative "ruby_to_perl/emitter_collections"
  require_relative "ruby_to_perl/emitter_runtime"
  require_relative "ruby_to_perl/emitter_classes"
  require_relative "ruby_to_perl/emitter_exceptions"
  require_relative "ruby_to_perl/sandbox"
end

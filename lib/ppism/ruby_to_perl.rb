# On PicoRuby, picoruby-ppism-r2p compiles this file and then the files it
# requires below, in that order, and picoruby-prism-ast stands in for prism.
require "prism" unless RUBY_ENGINE == "mruby"

module Ppism
  # Ruby (a subset) -> Perl source. It walks prism's tree: CRuby's prism gem,
  # or on PicoRuby the same tree from picoruby-prism-ast.
  module RubyToPerl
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
  end
end

unless RUBY_ENGINE == "mruby"
  require_relative "ruby_to_perl/type"
  require_relative "ruby_to_perl/types"
  require_relative "ruby_to_perl/prelude"
  require_relative "ruby_to_perl/emitter"
  require_relative "ruby_to_perl/emitter_collections"
  require_relative "ruby_to_perl/emitter_runtime"
end

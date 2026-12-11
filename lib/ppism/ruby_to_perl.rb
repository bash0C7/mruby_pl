require "prism"

module Ppism
  # Ruby (a subset) -> Perl source. Host only: it walks prism's tree, which
  # PicoRuby cannot hand to Ruby code (docs/plans/2026-12-11-ruby-to-perl-design.md).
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

require_relative "ruby_to_perl/type"
require_relative "ruby_to_perl/types"
require_relative "ruby_to_perl/prelude"
require_relative "ruby_to_perl/emitter"
require_relative "ruby_to_perl/emitter_collections"
require_relative "ruby_to_perl/emitter_runtime"

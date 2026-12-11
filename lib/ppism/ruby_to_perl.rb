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

    # The REPL front: the Perl first, then what the Ruby itself prints, so
    # the output can run to the end with no marker after it. Problems are
    # printed, not raised, because the caller is a UI that shows only output.
    def self.demo(src)
      begin
        perl = convert(src)
      rescue Unsupported => e
        puts "not converted: #{e.message}"
        return
      rescue => e
        # RangeError from picoruby-prism-ast for an integer past 64 bits
        # (no Bignum on PicoRuby), or a tree the converter did not expect.
        puts "not converted: #{e.class}: #{e.message}"
        return
      end
      puts "# Perl (ruby_to_perl)"
      print perl
      puts "# Output"
      begin
        Object.new.instance_eval { eval(src, binding) }
      rescue => e
        puts "#{e.class}: #{e.message}"
      end
    end
  end
end

unless RUBY_ENGINE == "mruby"
  require_relative "ruby_to_perl/type"
  require_relative "ruby_to_perl/types"
  require_relative "ruby_to_perl/types_classes"
  require_relative "ruby_to_perl/prelude"
  require_relative "ruby_to_perl/emitter"
  require_relative "ruby_to_perl/emitter_collections"
  require_relative "ruby_to_perl/emitter_runtime"
  require_relative "ruby_to_perl/emitter_classes"
  require_relative "ruby_to_perl/emitter_exceptions"
end

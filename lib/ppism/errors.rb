module Ppism
  class SyntaxError < StandardError; end

  class ParseError < SyntaxError
    attr_reader :line

    def initialize(message, line)
      super("line #{line}: #{message}")
      @line = line
    end
  end
end

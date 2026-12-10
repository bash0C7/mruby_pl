module Ppism
  class SyntaxError < StandardError; end

  class ParseError < SyntaxError
    attr_reader :line

    def initialize(message, line)
      super("line #{line}: #{message}")
      @line = line
    end
  end

  # Mirrors Prism::ParseResult: the tree is #value, problems are #errors.
  class ParseResult
    attr_reader :value, :errors

    def initialize(value, errors)
      @value = value
      @errors = errors
    end

    def success?
      @errors.empty?
    end
  end

  PARSERS = [:descent]

  def self.lex(src)
    Lexer.new(src).tokens
  end

  def self.parse(src, parser: :descent)
    raise ArgumentError, "unknown parser: #{parser.inspect}" unless PARSERS.include?(parser)
    begin
      ParseResult.new(DescentParser.new(lex(src)).parse, [])
    rescue ParseError => e
      ParseResult.new(nil, [e])
    end
  end
end

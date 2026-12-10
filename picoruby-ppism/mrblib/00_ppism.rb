module Ppism
  class SyntaxError < StandardError; end

  def self.lex(src)
    Lexer.new(src).tokens
  end
end

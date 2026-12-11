module Ppism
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
end

module Ppism
  # How Perl names become Ruby names. The Resolver gives the names and the
  # Emitter writes them out; both read them here, so neither reads the other.
  module Names
    R = "Ppism::Runtime"

    RUBY_RESERVED = ["BEGIN", "END", "alias", "and", "begin", "break", "case", "class", "def",
                     "defined?", "do", "else", "elsif", "end", "ensure", "false", "for", "if", "in",
                     "module", "next", "nil", "not", "or", "redo", "rescue", "retry", "return",
                     "self", "super", "then", "true", "undef", "unless", "until", "when", "while",
                     "yield", "__FILE__", "__LINE__", "__method__", "it"]
    # Sub names that would shadow methods the generated code or Ruby relies on.
    RUBY_TAKEN_METHODS = ["print", "puts", "p", "format", "sprintf", "printf", "loop", "raise",
                          "require", "load", "eval", "exit", "catch", "throw", "lambda", "proc",
                          "rand", "sleep", "gets", "open", "system", "send", "class", "freeze",
                          "hash", "inspect", "dup", "clone", "method", "tap", "then", "display",
                          "binding", "caller", "fork", "test", "select", "sub", "first", "sum",
                          "max", "min"]
    # Perl functions the Emitter writes itself; a sub of the program by one of
    # these names does not take a package's name.
    BUILTINS = ["print", "say", "printf", "sprintf", "join", "push", "unshift", "pop", "shift",
                "scalar", "reverse", "sort", "length", "lc", "uc", "lcfirst", "ucfirst", "int",
                "abs", "defined", "die", "warn", "undef", "map", "grep", "keys", "values", "each",
                "exists", "delete", "splice", "split", "substr", "index", "rindex", "chomp", "chop",
                "chr", "ord", "hex", "oct", "sqrt", "exp", "log", "sin", "cos", "atan2", "rand",
                "srand", "time", "exit", "ref", "bless", "wantarray", "open", "close", "eof",
                "readline", "eval", "quotemeta", "sprintf", "local", "lock", "fc", "uc", "binmode",
                "tie"]

    def self.base_name(sigil, name)
      base = name.split("::").join("__")
      base = "v_#{base}" if base[0] >= "A" && base[0] <= "Z"
      base = "#{base}_ary" if sigil == "@"
      base = "#{base}_h" if sigil == "%"
      base += "_" if RUBY_RESERVED.include?(base)
      base
    end

    def self.sub_name(name)
      n = name
      n = "v_#{n}" if n[0] >= "A" && n[0] <= "Z"
      n += "_" if RUBY_RESERVED.include?(n) || RUBY_TAKEN_METHODS.include?(n)
      n
    end
  end
end

module Ppism
  # Forms rewritten on the tokens, before any parser, into forms all three
  # parsers already read (so none of them needs a rule of its own):
  #   @$r[1, 2]  @{$r}[1]  @$h{a, b}  ->  $r->@[1, 2]  ($r)->@[1]  $h->@{a, b}
  #   defined &name  exists &name     ->  defined \&name  exists \&name
  # The Emitter reads defined / exists of \&name as "is the sub there", not
  # as a call of the sub.
  module TokenRewrite
    def self.rewrite(tokens)
      sub_checks(slices(tokens))
    end

    def self.op?(t, o)
      t && t[0] == :op && t[1] == o
    end

    def self.subscript?(t)
      op?(t, "[") || op?(t, "{")
    end

    def self.slices(tokens)
      return tokens unless tokens.any? { |t| op?(t, "@") }
      out = []
      i = 0
      while i < tokens.size
        t = tokens[i]
        if op?(t, "@") && tokens[i + 1] && tokens[i + 1][0] == :scalar && subscript?(tokens[i + 2])
          out << tokens[i + 1] << [:op, "->", t[2]] << t
          i = quote_word_key(tokens, i + 2, out)
          next
        end
        if op?(t, "@") && op?(tokens[i + 1], "{") && !op?(out[-1], "->")
          close = matching(tokens, i + 1)
          if close && subscript?(tokens[close + 1])
            out << [:op, "(", t[2]]
            out.concat(slices(tokens[(i + 2)...close]))
            out << [:op, ")", t[2]] << [:op, "->", t[2]] << t
            i = quote_word_key(tokens, close + 1, out)
            next
          end
        end
        out << t
        i += 1
      end
      out
    end

    # @$h{a} names the key "a", as $h{a} does, but ->@{a} would call a():
    # a lone word between the braces becomes a string. Returns where to go on.
    def self.quote_word_key(tokens, k, out)
      if op?(tokens[k], "{") && tokens[k + 1] && tokens[k + 1][0] == :ident && op?(tokens[k + 2], "}")
        out << tokens[k] << [:str, tokens[k + 1][1], tokens[k + 1][2]]
        return k + 2
      end
      k
    end

    def self.sub_checks(tokens)
      out = []
      tokens.each_with_index do |t, i|
        if op?(t, "&") && tokens[i + 1] && tokens[i + 1][0] == :ident
          prev = out[-1]
          prev = out[-2] if op?(prev, "(")
          out << [:op, "\\", t[2]] if prev && prev[0] == :ident && (prev[1] == "defined" || prev[1] == "exists")
        end
        out << t
      end
      out
    end

    # The index of the } that closes the { at +open+, or nil.
    def self.matching(tokens, open)
      depth = 0
      k = open
      while (t = tokens[k]) && t[0] != :eof
        if op?(t, "{")
          depth += 1
        elsif op?(t, "}")
          depth -= 1
          return k if depth == 0
        end
        k += 1
      end
      nil
    end
  end
end

module Ppism
  # use constant, on the tokens before any parser sees them, so the three
  # parsers need no rule of their own:
  #   use constant PI => 3.14;            ->  sub PI { 3.14 }
  #   use constant { A => 1, B => 2 };    ->  sub A { 1 } sub B { 2 }
  # and each later bare PI becomes PI(), which every parser reads as a call
  # with no arguments, so PI * 2 is PI() * 2 as perl reads it (the constant's
  # empty prototype). Not rewritten: a hash key ($h{PI}, PI => ...), a method
  # name (->PI), a call already with parentheses, and sub PI itself.
  # The value is computed at each call rather than once at compile time.
  module Constants
    OPEN = ["(", "[", "{"]
    CLOSE = [")", "]", "}"]

    def self.rewrite(tokens)
      return tokens unless tokens.any? { |t| t[0] == :ident && t[1] == "constant" }
      out = []
      names = {}
      i = 0
      while i < tokens.size
        t = tokens[i]
        if word?(t, "use") && word?(tokens[i + 1], "constant")
          j, defs = read(tokens, i + 2)
          if defs
            defs.each do |name, value, line|
              names[name] = true
              out << [:ident, "sub", line] << [:ident, name, line] << [:op, "{", line]
              value.each { |v| out << v }
              out << [:op, "}", line]
            end
            i = j
            next
          end
        end
        out << t
        if t[0] == :ident && names[t[1]] && bare?(tokens, i)
          out << [:op, "(", t[2]] << [:op, ")", t[2]]
        end
        i += 1
      end
      out
    end

    def self.word?(t, w)
      t && t[0] == :ident && t[1] == w
    end

    def self.op?(t, o)
      t && t[0] == :op && t[1] == o
    end

    def self.bare?(tokens, i)
      prev = i > 0 ? tokens[i - 1] : nil
      nxt = tokens[i + 1]
      return false if op?(nxt, "=>") || op?(nxt, "(")
      return false if op?(prev, "->") || word?(prev, "sub")
      return false if op?(prev, "{") && op?(nxt, "}")
      true
    end

    # [index after the statement, [[name, value tokens, line], ...]], or
    # [k, nil] for a form this does not know (the parser then skips the use).
    def self.read(tokens, k)
      if op?(tokens[k], "{")
        defs = []
        k += 1
        until op?(tokens[k], "}")
          name, k = pair_name(tokens, k)
          return [k, nil] unless name
          value, k = value_until(tokens, k, [",", "}"])
          defs << [name, value, tokens[k][2]]
          k += 1 if op?(tokens[k], ",")
          return [k, nil] if tokens[k].nil? || tokens[k][0] == :eof
        end
        k += 1
        return [k, nil] unless op?(tokens[k], ";")
        return [k + 1, defs]
      end
      name, k = pair_name(tokens, k)
      return [k, nil] unless name
      value, k = value_until(tokens, k, [";"])
      return [k, nil] unless op?(tokens[k], ";")
      [k + 1, [[name, value, tokens[k][2]]]]
    end

    # NAME => or NAME , (the name may be quoted).
    def self.pair_name(tokens, k)
      t = tokens[k]
      return [nil, k] unless t && (t[0] == :ident || t[0] == :str || t[0] == :dstr)
      return [nil, k] unless op?(tokens[k + 1], "=>") || op?(tokens[k + 1], ",")
      [t[1], k + 2]
    end

    # The tokens up to one of +stops+ outside any brackets.
    def self.value_until(tokens, k, stops)
      value = []
      depth = 0
      while (t = tokens[k]) && t[0] != :eof
        break if depth == 0 && t[0] == :op && stops.include?(t[1])
        depth += 1 if t[0] == :op && OPEN.include?(t[1])
        depth -= 1 if t[0] == :op && CLOSE.include?(t[1])
        value << t
        k += 1
      end
      [value, k]
    end
  end
end

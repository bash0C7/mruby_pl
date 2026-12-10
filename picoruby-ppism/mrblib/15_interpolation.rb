module Ppism
  # Turns the raw body of a double-quoted string into a node. Every parser
  # strategy calls this for a :dstr token, so interpolation is written once.
  module Interpolation
    ESCAPES = { "n" => "\n", "t" => "\t", "r" => "\r", "0" => "\0", "e" => "\e", "a" => "\a" }

    def self.parse(raw, line)
      parts = []
      buf = ""
      i = 0
      while i < raw.size
        c = raw[i]
        if c == "\\" && i + 1 < raw.size
          e = raw[i + 1]
          buf += (ESCAPES[e] || e)
          i += 2
        elsif c == "$" && raw[i + 1] == "#" && name_start?(raw[i + 2])
          parts << [:str, buf, line] unless buf.empty?
          buf = ""
          name, i = read_name(raw, i + 2)
          parts << [:arylen, name, line]
        elsif c == "$" && (name_start?(raw[i + 1]) || raw[i + 1] == "{")
          parts << [:str, buf, line] unless buf.empty?
          buf = ""
          node, i = scalar_part(raw, i + 1, line)
          parts << node
        elsif c == "@" && name_start?(raw[i + 1])
          parts << [:str, buf, line] unless buf.empty?
          buf = ""
          name, i = read_name(raw, i + 1)
          parts << [:av, name, line]
        else
          buf += c
          i += 1
        end
      end
      parts << [:str, buf, line] unless buf.empty?
      return [:str, "", line] if parts.empty?
      return parts[0] if parts.size == 1 && parts[0][0] == :str
      [:interp, parts, line]
    end

    def self.scalar_part(raw, i, line)
      if raw[i] == "{"
        close = raw.index("}", i)
        raise ParseError.new("unterminated ${ in string", line) unless close
        return [[:sv, raw[(i + 1)...close], line], close + 1]
      end
      name, i = read_name(raw, i)
      if raw[i] == "["
        close = raw.index("]", i)
        if close
          index = parse_subscript(raw[(i + 1)...close], line)
          return [[:elem, name, index, line], close + 1]
        end
      end
      [[:sv, name, line], i]
    end

    def self.parse_subscript(src, line)
      tokens = Lexer.new(src + ";").tokens.map { |t| [t[0], t[1], line] }
      tree = DescentParser.new(tokens).parse
      tree[1][0]
    end

    def self.read_name(raw, i)
      start = i
      i += 1 while i < raw.size && name_char?(raw[i])
      [raw[start...i], i]
    end

    def self.name_start?(c)
      c && ((c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || c == "_")
    end

    def self.name_char?(c)
      name_start?(c) || (c >= "0" && c <= "9")
    end
  end
end

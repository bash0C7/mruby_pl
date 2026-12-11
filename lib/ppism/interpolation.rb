module Ppism
  # Turns the raw body of a double-quoted string (or a pattern) into a node.
  # Every parser strategy calls this for :dstr, :match, :subst and :qr
  # tokens, so interpolation is written once.
  module Interpolation
    ESCAPES = { "n" => "\n", "t" => "\t", "r" => "\r", "0" => "\0", "e" => "\e", "a" => "\a", "f" => "\f" }
    CASE_FNS = { "U" => "uc", "L" => "lc", "Q" => "quotemeta" }
    # Punctuation variables that interpolate ("$1" is handled apart).
    SPECIAL = "&`'@!."

    # regex: true keeps backslash escapes as written (the pattern engine reads
    # them) and leaves a `$` that ends the pattern or a group as an anchor.
    def self.parse(raw, line, regex: false)
      st = { frames: [[nil, []]], buf: "", pending: nil, line: line }
      i = 0
      while i < raw.size
        c = raw[i]
        if c == "\\" && i + 1 < raw.size
          i = escape(raw, i, st, regex)
        elsif c == "$" && raw[i + 1] == "#" && (raw[i + 2] == "{" || (raw[i + 2] == "$" && name_start?(raw[i + 3])))
          j = raw[i + 2] == "{" ? matching(raw, i + 2, true, line) + 1 : read_name(raw, i + 3)[1]
          add(st, parse_code(raw[i...j], line))
          i = j
        elsif c == "$" && raw[i + 1] == "#" && name_start?(raw[i + 2])
          name, i = read_name(raw, i + 2)
          add(st, [:arylen, name, line])
        elsif c == "$" && (name_start?(raw[i + 1]) || raw[i + 1] == "{" || raw[i + 1] == ":" ||
                           (raw[i + 1] == "$" && name_start?(raw[i + 2])))
          node, i = scalar_part(raw, i, line)
          add(st, node)
        elsif c == "$" && raw[i + 1] == "+" && raw[i + 2] == "{" && !regex
          close = matching(raw, i + 2, true, line)
          add(st, parse_code(raw[i..close], line))
          i = close + 1
        elsif c == "$" && digit?(raw[i + 1])
          j = i + 1
          j += 1 while digit?(raw[j])
          add(st, [:sv, raw[(i + 1)...j], line])
          i = j
        elsif c == "$" && raw[i + 1] == ";"
          # $; (the multi-dimensional key separator), also in a pattern: a
          # $ that anchors is never followed by ;.
          add(st, [:sv, ";", line])
          i += 2
        elsif c == "$" && raw[i + 1] && SPECIAL.include?(raw[i + 1]) && !regex
          add(st, [:sv, raw[i + 1], line])
          i += 2
        elsif c == "@" && (raw[i + 1] == "{" || (raw[i + 1] == "$" && name_start?(raw[i + 2])))
          # @{ expr } and @$name, each maybe sliced: @{$r}[1, 2], @$h{qw(a b)}.
          j = raw[i + 1] == "{" ? matching(raw, i + 1) + 1 : read_name(raw, i + 2)[1]
          j = matching(raw, j) + 1 if (raw[j] == "[" || raw[j] == "{") && matching(raw, j, false)
          add(st, parse_code(raw[i...j], line))
          i = j
        elsif c == "@" && name_start?(raw[i + 1])
          start = i
          name, j = read_name(raw, i + 1)
          if (raw[j] == "[" || raw[j] == "{") && matching(raw, j, false)
            close = matching(raw, j)
            add(st, parse_code(raw[start..close], line))
            i = close + 1
          else
            add(st, [:av, name, line])
            i = j
          end
        else
          if st[:pending]
            c = st[:pending] == "ucfirst" ? c.upcase : c.downcase
            st[:pending] = nil
          end
          st[:buf] += c
          i += 1
        end
      end
      flush(st)
      close_frame(st) while st[:frames].size > 1
      parts = st[:frames][0][1]
      return [:str, "", line] if parts.empty?
      return parts[0] if parts.size == 1 && parts[0][0] == :str
      [:interp, parts, line]
    end

    # Returns the index after the escape.
    def self.escape(raw, i, st, regex)
      e = raw[i + 1]
      if regex && !CASE_FNS[e] && e != "E"
        st[:buf] += "\\" + e
      elsif CASE_FNS[e]
        flush(st)
        st[:frames] << [CASE_FNS[e], [], st[:pending]]
        st[:pending] = nil
      elsif e == "E"
        flush(st)
        close_frame(st) if st[:frames].size > 1
      elsif e == "u" || e == "l"
        flush(st)
        fn = e == "u" ? "ucfirst" : "lcfirst"
        frame = st[:frames][-1]
        # perl reads \L\u as \u\L: the first letter is cased after the rest.
        if st[:frames].size > 1 && frame[1].empty? && frame[2].nil?
          frame[2] = fn
        else
          st[:pending] = fn
        end
      elsif e == "x" && raw[i + 2] == "{"
        close = raw.index("}", i)
        st[:buf] += raw[(i + 3)...close].to_i(16).chr
        return close + 1
      elsif e == "x"
        j = i + 2
        j += 1 while j < i + 4 && hex_digit?(raw[j])
        st[:buf] += raw[(i + 2)...j].to_i(16).chr
        return j
      else
        ch = ESCAPES[e] || e
        if st[:pending]
          ch = st[:pending] == "ucfirst" ? ch.upcase : ch.downcase
          st[:pending] = nil
        end
        st[:buf] += ch
      end
      i + 2
    end

    def self.flush(st)
      return if st[:buf].empty?
      st[:frames][-1][1] << [:str, st[:buf], st[:line]]
      st[:buf] = ""
    end

    def self.add(st, node)
      flush(st)
      if st[:pending]
        node = [:call, st[:pending], [node], st[:line]]
        st[:pending] = nil
      end
      st[:frames][-1][1] << node
    end

    # \U ... \E becomes uc(...) around the parts in between, inside the
    # ucfirst / lcfirst of a \u / \l next to the \U.
    def self.close_frame(st)
      fn, parts, outer = st[:frames].pop
      line = st[:line]
      inner = if parts.empty?
                [:str, "", line]
              elsif parts.size == 1
                parts[0]
              else
                [:interp, parts, line]
              end
      node = [:call, fn, [inner], line]
      node = [:call, outer, [node], line] if outer
      st[:frames][-1][1] << node
    end

    # $x, ${x}, $x[...], $x{...} and arrow chains like $r->[0]{k}; also the
    # dereferences $$r, $$r[0], $$h{k} and ${ expr }, with subscripts after.
    def self.scalar_part(raw, i, line)
      start = i
      if raw[i + 1] == "{"
        close = matching(raw, i + 1, true, line)
        inner = raw[(i + 2)...close]
        return [[:sv, inner, line], close + 1] if name_only?(inner)
        j = close + 1
        chained = true
      else
        deref = raw[i + 1] == "$"
        name, j = read_name(raw, deref ? i + 2 : i + 1)
        chained = deref
      end
      loop do
        if (raw[j] == "[" || raw[j] == "{") && matching(raw, j, false)
          j = matching(raw, j) + 1
          chained = true
        elsif raw[j] == "-" && raw[j + 1] == ">" && (raw[j + 2] == "[" || raw[j + 2] == "{") && matching(raw, j + 2, false)
          j = matching(raw, j + 2) + 1
          chained = true
        else
          break
        end
      end
      return [[:sv, name, line], j] unless chained
      [parse_code(raw[start...j], line), j]
    end

    def self.name_only?(s)
      return false if s.empty? || !name_start?(s[0])
      s.each_char { |ch| return false unless name_char?(ch) }
      true
    end

    def self.matching(raw, open_at, must = true, line = 0)
      open = raw[open_at]
      close = { "[" => "]", "{" => "}", "(" => ")" }[open]
      depth = 0
      k = open_at
      while k < raw.size
        if raw[k] == "\\"
          k += 2
          next
        end
        depth += 1 if raw[k] == open
        if raw[k] == close
          depth -= 1
          return k if depth == 0
        end
        k += 1
      end
      opener = open_at > 0 && raw[open_at - 1] == "$" ? "$" + open : open
      raise ParseError.new("unterminated #{opener} in string", line) if must
      nil
    end

    # Perl code inside a string or a s///e replacement, parsed as one
    # expression with the hand-written parser. Not with the parser the
    # program was read with: Racc and Lrama read a whole program, not one
    # expression, so every parser hands its strings here and the trees agree.
    def self.parse_code(src, line)
      tokens = TokenRewrite.rewrite(Lexer.new(src + ";").tokens.map { |t| [t[0], t[1], line] })
      tree = DescentParser.new(tokens).parse
      tree[1][0]
    end

    def self.read_name(raw, i)
      start = i
      loop do
        i += 1 while i < raw.size && name_char?(raw[i])
        if raw[i] == ":" && raw[i + 1] == ":" && name_start?(raw[i + 2])
          i += 2
        else
          break
        end
      end
      [raw[start...i], i]
    end

    def self.name_start?(c)
      c && ((c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || c == "_")
    end

    def self.name_char?(c)
      name_start?(c) || digit?(c)
    end

    def self.digit?(c)
      c && c >= "0" && c <= "9"
    end

    def self.hex_digit?(c)
      c && (digit?(c) || (c >= "a" && c <= "f") || (c >= "A" && c <= "F"))
    end
  end
end

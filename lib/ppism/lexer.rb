module Ppism

  # Tokens are [type, value, line] arrays: PicoRuby has no Struct by default.
  #
  # Perl's lexer has to know whether a term or an operator comes next: `/`
  # divides after a value and starts a pattern elsewhere, `%h` is a hash but
  # `$a % 2` a modulus. value_before? answers that from the previous token.
  class Lexer
    OPS3 = ["<=>", "**=", "||=", "&&=", "...", "//=", "<<=", ">>="]
    OPS2 = ["==", "!=", "<=", ">=", ".=", "+=", "-=", "*=", "/=", "&&", "||",
            "..", "++", "--", "=>", "**", "->", "=~", "!~", "::", "%=", "//",
            "&=", "|=", "^=", "<<", ">>", "^^"]
    OPS1 = ["=", "+", "-", "*", "/", "%", ".", "<", ">", "!", "?", ":",
            ";", ",", "(", ")", "{", "}", "[", "]", "\\", "&", "|", "^", "~", "$", "@"]
    # Punctuation variables read as one name after `$`.
    SPECIAL_VARS = "&`'+!@/\\,;.0\"<>"
    PAIRS = { "(" => ")", "[" => "]", "{" => "}", "<" => ">" }

    # The text after __END__ / __DATA__, which <DATA> reads.
    attr_reader :data

    def initialize(src)
      @data = nil
      @src = src
      @pos = 0
      @line = 1
      @tokens = []
      @heredocs = []
    end

    def tokens
      until eof?
        skip_space
        break if eof?
        lex_one
      end
      raise ParseError.new("heredoc #{@heredocs[0][1]} has no terminator", @line) unless @heredocs.empty?
      push(:eof, nil)
      @tokens
    end

    private

    def eof?
      @pos >= @src.size
    end

    def peek(n = 0)
      @src[@pos + n]
    end

    def push(type, value)
      @tokens << [type, value, @line]
    end

    def skip_space
      until eof?
        c = peek
        if c == "\n"
          @line += 1
          @pos += 1
          read_heredoc_bodies unless @heredocs.empty?
          skip_pod if peek == "=" && word_start?(peek(1))
        elsif c == " " || c == "\t" || c == "\r"
          @pos += 1
        elsif c == "#"
          @pos += 1 while !eof? && peek != "\n"
        elsif c == "=" && @pos == 0 && word_start?(peek(1))
          skip_pod
        else
          break
        end
      end
    end

    # POD: from a line starting with =word to the line starting with =cut.
    def skip_pod
      loop do
        line_end = @src.index("\n", @pos) || @src.size
        text = @src[@pos...line_end]
        @pos = line_end
        if text.start_with?("=cut") || eof?
          return
        end
        @pos += 1
        @line += 1
      end
    end

    def digit?(c)
      c && c >= "0" && c <= "9"
    end

    def word_char?(c)
      c && ((c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || c == "_" || digit?(c))
    end

    def word_start?(c)
      word_char?(c) && !digit?(c)
    end

    # After a value, `%` and `/` are operators; otherwise they start a hash or
    # a pattern. A word is not a value: `split /,/` and `keys %h` take terms.
    def value_before?
      last = @tokens[-1]
      return false unless last
      case last[0]
      when :num, :str, :dstr, :scalar, :array, :hash, :arylen, :qw, :match, :subst, :trans, :qr, :readline
        true
      when :op
        last[1] == ")" || last[1] == "]" || last[1] == "}"
      else
        false
      end
    end

    # The file tests ppism runs (-e $f): each letter is a named unary operator.
    FILE_TESTS = "efdszrwxl"

    # -e before an operand, where a value does not come first ($a -e is a
    # minus) and the letter stands alone, not -e => (a string) nor -s/a/b/.
    def file_test_here?
      return false unless peek == "-" && peek(1) && FILE_TESTS.include?(peek(1)) && !value_before?
      after = peek(2)
      return false unless after.nil? || [" ", "\t", "$", "(", "\"", "'", "@", ";", ")", "}"].include?(after)
      k = @pos + 2
      k += 1 while @src[k] == " " || @src[k] == "\t"
      !(@src[k] == "=" && @src[k + 1] == ">")
    end

    def lex_one
      c = peek
      if (c == "@" || c == "%" || c == "$") && peek(1) == "*" && last_op?("->")
        @pos += 2
        push(:op, c + "*")
      elsif file_test_here?
        push(:ident, "-" + peek(1))
        @pos += 2
      elsif digit?(c)
        lex_number
      elsif c == "\""
        push(:dstr, read_delimited("\""))
      elsif c == "'"
        push(:str, unescape_single(read_delimited("'")))
      elsif c == "$"
        lex_dollar
      elsif c == "@" && (word_start?(peek(1)) || peek(1) == "_" || (peek(1) == ":" && peek(2) == ":"))
        @pos += 1
        push(:array, read_name)
      elsif c == "%" && word_start?(peek(1)) && !value_before?
        @pos += 1
        push(:hash, read_name)
      elsif c == "%" && peek(1) == "+" && !value_before?
        # %+: the named captures of the last match.
        @pos += 2
        push(:hash, "+")
      elsif word_start?(c)
        lex_word
      elsif c == "/" && !value_before?
        push(:match, [read_delimited("/"), read_flags])
      elsif c == "<" && peek(1) == "<" && !value_before? && heredoc_start?
        lex_heredoc
      elsif c == "<" && !value_before? && readline_here?
        lex_readline
      else
        lex_op
      end
    end

    def last_op?(v)
      t = @tokens[-1]
      t && t[0] == :op && t[1] == v
    end

    def lex_dollar
      n = peek(1)
      if n == "#" && (peek(2) == "$" || peek(2) == "{")
        @pos += 2
        push(:op, "$#")
      elsif n == "#" && word_start?(peek(2))
        @pos += 2
        push(:arylen, read_name)
      elsif word_start?(n) || n == "_" || (n == ":" && peek(2) == ":")
        @pos += 1
        push(:scalar, read_name)
      elsif digit?(n)
        @pos += 1
        start = @pos
        @pos += 1 while digit?(peek)
        push(:scalar, @src[start...@pos])
      elsif n == "$" || n == "{"
        @pos += 1
        push(:op, "$")
      elsif n && SPECIAL_VARS.include?(n)
        @pos += 2
        push(:scalar, n)
      else
        lex_op
      end
    end

    def read_word
      start = @pos
      @pos += 1 while word_char?(peek)
      @src[start...@pos]
    end

    # A name may be package-qualified: Foo::Bar::baz.
    def read_name
      name = read_word
      while peek == ":" && peek(1) == ":" && word_start?(peek(2))
        @pos += 2
        name += "::" + read_word
      end
      name
    end

    QUOTE_LIKE = ["q", "qq", "qw", "m", "qr", "s", "tr", "y"]

    def lex_word
      start = @pos
      word = read_name
      if word == "__END__" || word == "__DATA__"
        line_end = @src.index("\n", @pos)
        @data = line_end ? @src[(line_end + 1)..-1] : ""
        @pos = @src.size
      elsif QUOTE_LIKE.include?(word) && quote_delimiter?
        lex_quote_like(word)
      elsif word == "x" && peek == "=" && peek(1) != "=" && peek(1) != "~" && value_before?
        @pos += 1
        push(:op, "x=")
      else
        push(:ident, word)
      end
    end

    # q( ), s{ }{ } ...: the delimiter follows the word, maybe after spaces,
    # but `=>` and `,` after the word mean it is a plain word (a hash key).
    def quote_delimiter?
      i = @pos
      i += 1 while @src[i] == " "
      c = @src[i]
      return false if c.nil? || word_char?(c) || c == " " || c == "\n" || c == ";" || c == ","
      return false if c == "=" && (@src[i + 1] == ">" || @src[i + 1] == "=" || @src[i + 1] == "~")
      return false if c == ")" || c == "}" || c == "]"
      @pos = i
      true
    end

    def lex_quote_like(word)
      open = peek
      case word
      when "q" then push(:str, unescape_single(read_delimited(open)))
      when "qq" then push(:dstr, read_delimited(open))
      when "qw" then push(:qw, split_words(read_delimited(open)))
      when "m" then push(:match, [read_delimited(open), read_flags])
      when "qr" then push(:qr, [read_delimited(open), read_flags])
      when "s", "tr", "y"
        from = read_delimited(open)
        if PAIRS[open]
          skip_space
          open = peek
        else
          @pos -= 1
        end
        to = read_delimited(open)
        push(word == "s" ? :subst : :trans, [from, to, read_flags])
      end
    end

    def read_flags
      start = @pos
      @pos += 1 while word_char?(peek) && !digit?(peek)
      @src[start...@pos]
    end

    def split_words(body)
      words = []
      cur = ""
      body.each_char do |ch|
        if ch == " " || ch == "\n" || ch == "\t"
          words << cur unless cur.empty?
          cur = ""
        else
          cur += ch
        end
      end
      words << cur unless cur.empty?
      words
    end

    def lex_number
      start = @pos
      if peek == "0" && (peek(1) == "x" || peek(1) == "X" || peek(1) == "b" || peek(1) == "B")
        base = (peek(1) == "x" || peek(1) == "X") ? 16 : 2
        @pos += 2
        s = @pos
        @pos += 1 while word_char?(peek)
        return push(:num, int_literal(@src[s...@pos].delete("_"), base))
      end
      @pos += 1 while digit?(peek) || peek == "_"
      float = false
      if peek == "." && digit?(peek(1))
        float = true
        @pos += 1
        @pos += 1 while digit?(peek) || peek == "_"
      end
      if (peek == "e" || peek == "E") && (digit?(peek(1)) || ((peek(1) == "-" || peek(1) == "+") && digit?(peek(2))))
        float = true
        @pos += 2
        @pos += 1 while digit?(peek)
      end
      text = @src[start...@pos].delete("_")
      if float
        push(:num, text.to_f)
      elsif text.size > 1 && text[0] == "0"
        push(:num, int_literal(text, 8))
      else
        push(:num, int_literal(text, 10))
      end
    end

    IV_MAX = 9223372036854775807

    # Past IV_MAX Perl keeps a UV up to 2**64 - 1 and a double beyond.
    # Without bigint, String#to_i raises there, so the digits are summed
    # into a Runtime::Uv instead. The literal is that value, not a token to
    # build one later: Runtime::Uv is the one place that does UV arithmetic.
    def int_literal(text, base)
      v = text.to_i(base)
      return v if v <= IV_MAX
      uv_literal(text, base)
    rescue RangeError
      uv_literal(text, base)
    end

    def uv_literal(text, base)
      q = 0
      r = 0
      f = 0.0
      big = false
      text.each_char do |c|
        d = c.to_i(base)
        f = f * base + d
        next if big
        t = r * base + d
        if q > (Runtime::Uv::HIGH_Q - t / 10) / base
          big = true
          next
        end
        q = q * base + t / 10
        r = t % 10
      end
      return f if big
      Runtime::Uv.new(q, r).plus(0) || f
    end

    # Returns the raw body between the delimiter at @pos and its closer;
    # escapes are resolved by the caller, because double-quoted bodies still
    # need interpolation. Bracket pairs nest: q(a(b)c).
    def read_delimited(open)
      close = PAIRS[open] || open
      depth = 0
      @pos += 1
      start = @pos
      loop do
        raise ParseError.new("unterminated string", @line) if eof?
        c = peek
        if c == "\\"
          @line += 1 if peek(1) == "\n"
          @pos += 2
          next
        end
        if c == close && depth == 0
          break
        elsif c == close
          depth -= 1
        elsif c == open && close != open
          depth += 1
        end
        @line += 1 if c == "\n"
        @pos += 1
      end
      body = @src[start...@pos]
      @pos += 1
      body
    end

    def unescape_single(body)
      out = ""
      i = 0
      while i < body.size
        if body[i] == "\\" && (body[i + 1] == "'" || body[i + 1] == "\\")
          out += body[i + 1]
          i += 2
        else
          out += body[i]
          i += 1
        end
      end
      out
    end

    # ---- heredocs ----------------------------------------------------------

    def heredoc_start?
      c = peek(2)
      c = peek(3) if c == "~"
      c == "\"" || c == "'" || word_start?(c)
    end

    # The token is pushed now with an empty body; the body is read when the
    # lexer reaches the end of this line (read_heredoc_bodies).
    def lex_heredoc
      @pos += 2
      indent = false
      if peek == "~"
        indent = true
        @pos += 1
      end
      quote = nil
      if peek == "\"" || peek == "'"
        quote = peek
        tag = read_delimited(quote)
      else
        tag = read_word
      end
      push(quote == "'" ? :str : :dstr, "")
      @heredocs << [@tokens.size - 1, tag, indent]
    end

    def read_heredoc_bodies
      @heredocs.each do |index, tag, indent|
        lines = []
        loop do
          raise ParseError.new("heredoc #{tag} has no terminator", @line) if eof?
          line_end = @src.index("\n", @pos) || @src.size
          text = @src[@pos...line_end]
          @pos = line_end < @src.size ? line_end + 1 : line_end
          @line += 1
          if (indent ? text.lstrip : text) == tag
            lines = dedent(lines, text[0, text.size - text.lstrip.size]) if indent
            break
          end
          lines << text
        end
        @tokens[index][1] = lines.map { |l| l + "\n" }.join
      end
      @heredocs = []
    end

    def dedent(lines, prefix)
      lines.map { |l| l.start_with?(prefix) ? l[prefix.size..-1] : l.lstrip }
    end

    # ---- <STDIN> / <$fh> -----------------------------------------------------

    def readline_here?
      i = @pos + 1
      i += 1 if @src[i] == "$"
      return false unless word_start?(@src[i])
      i += 1 while word_char?(@src[i])
      @src[i] == ">"
    end

    def lex_readline
      @pos += 1
      start = @pos
      @pos += 1 until peek == ">"
      push(:readline, @src[start...@pos])
      @pos += 1
    end

    def lex_op
      [OPS3, OPS2, OPS1].each do |ops|
        ops.each do |op|
          if @src[@pos, op.size] == op
            @pos += op.size
            push(:op, op)
            return
          end
        end
      end
      raise ParseError.new("unexpected character #{peek.inspect}", @line)
    end
  end
end

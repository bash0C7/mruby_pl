module MrubyPl
  class SyntaxError < StandardError; end

  # Tokens are [type, value, line] arrays: PicoRuby has no Struct by default.
  class Lexer
    OPS3 = ["<=>", "**=", "||=", "&&=", "..."]
    OPS2 = ["==", "!=", "<=", ">=", ".=", "+=", "-=", "*=", "/=", "&&", "||",
            "..", "++", "--", "=>", "**", "->", "=~", "!~", "::", "%="]
    OPS1 = ["=", "+", "-", "*", "/", "%", ".", "<", ">", "!", "?", ":",
            ";", ",", "(", ")", "{", "}", "[", "]", "\\"]

    def initialize(src)
      @src = src
      @pos = 0
      @line = 1
      @tokens = []
    end

    def tokens
      until eof?
        skip_space
        break if eof?
        lex_one
      end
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
        elsif c == " " || c == "\t" || c == "\r"
          @pos += 1
        elsif c == "#"
          @pos += 1 while !eof? && peek != "\n"
        else
          break
        end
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

    # After a value, `%` and `/` are operators; otherwise they start a hash or a pattern.
    def value_before?
      last = @tokens[-1]
      return false unless last
      case last[0]
      when :num, :str, :dstr, :scalar, :array, :hash, :arylen, :qw, :ident
        true
      when :op
        last[1] == ")" || last[1] == "]" || last[1] == "}"
      else
        false
      end
    end

    def lex_one
      c = peek
      if digit?(c)
        lex_number
      elsif c == "\""
        push(:dstr, read_quoted("\""))
      elsif c == "'"
        push(:str, unescape_single(read_quoted("'")))
      elsif c == "$" && peek(1) == "#" && word_start?(peek(2))
        @pos += 2
        push(:arylen, read_word)
      elsif c == "$" && (word_start?(peek(1)) || peek(1) == "_")
        @pos += 1
        push(:scalar, read_word)
      elsif c == "@" && (word_start?(peek(1)) || peek(1) == "_")
        @pos += 1
        push(:array, read_word)
      elsif c == "%" && word_start?(peek(1)) && !value_before?
        @pos += 1
        push(:hash, read_word)
      elsif word_start?(c)
        lex_word
      else
        lex_op
      end
    end

    def read_word
      start = @pos
      @pos += 1 while word_char?(peek)
      @src[start...@pos]
    end

    def lex_word
      word = read_word
      if word == "qw" && !eof? && "([{/".include?(peek)
        body = read_quoted(closer_of(peek))
        push(:qw, split_words(body))
      else
        push(:ident, word)
      end
    end

    def closer_of(c)
      case c
      when "(" then ")"
      when "[" then "]"
      when "{" then "}"
      else c
      end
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
      @pos += 1 while digit?(peek) || peek == "_"
      if peek == "." && digit?(peek(1))
        @pos += 1
        @pos += 1 while digit?(peek)
        push(:num, @src[start...@pos].delete("_").to_f)
      else
        push(:num, @src[start...@pos].delete("_").to_i)
      end
    end

    # Returns the raw body; escapes are resolved by the caller, because
    # double-quoted bodies still need interpolation.
    def read_quoted(close)
      @pos += 1
      start = @pos
      until peek == close
        raise SyntaxError, "line #{@line}: unterminated string" if eof?
        @line += 1 if peek == "\n"
        @pos += (peek == "\\" ? 2 : 1)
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
      raise SyntaxError, "line #{@line}: unexpected character #{peek.inspect}"
    end
  end
end

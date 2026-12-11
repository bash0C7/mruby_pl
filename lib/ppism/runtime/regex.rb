module Ppism
  # Perl patterns on the Regexp the VM has (mruby-regexp on the host,
  # picoruby-regexp on PicoRuby): only match(str, pos), MatchData#[],
  # begin / end and pre_match / post_match are relied on.
  module Runtime
    # qr//: the source and flags, so it can be interpolated into a bigger
    # pattern or used alone.
    class Qr
      attr_reader :source, :flags

      def initialize(source, flags)
        @source = source
        @flags = flags
      end

      def to_s
        "(?^#{@flags}:#{@source})"
      end
    end

    def self.qr(src, flags)
      Qr.new(src, flags.delete("go"))
    end

    # A value interpolated into a pattern: a qr// keeps its flags as an
    # inline group, anything else is text that is already pattern syntax.
    def self.pattern_str(v)
      return "(?#{v.flags.include?("i") ? "i" : ""}:#{v.source})" if v.is_a?(Qr)
      str(v)
    end

    def self.re(src, flags)
      @re_cache ||= {}
      key = flags + "/" + src
      cached = @re_cache[key]
      return cached if cached
      opts = 0
      opts |= Regexp::IGNORECASE if flags.include?("i")
      opts |= Regexp::EXTENDED if flags.include?("x")
      opts |= Regexp::MULTILINE if flags.include?("s")
      re = Regexp.new(portable_re_src(src), opts)
      @re_cache[key] = re
    end

    CLASS_ESCAPES = { "b" => "\\x08", "a" => "\\x07", "e" => "\\x1b" }

    # Inside [...] Perl's \b is a backspace, \a a bell, \e an escape.
    # PicoRuby's regexp engine refuses those three in a class, so they are
    # written as hex there, which every engine reads the same way.
    def self.portable_re_src(src)
      return src unless src.include?("\\")
      out = +""
      in_class = false
      i = 0
      while i < src.size
        c = src[i]
        if c == "\\" && i + 1 < src.size
          n = src[i + 1]
          out << (in_class && CLASS_ESCAPES[n] ? CLASS_ESCAPES[n] : c + n)
          i += 2
          next
        end
        if !in_class && c == "["
          in_class = true
          out << c
          i += 1
          # A ] right after [ or [^ is a member, not the end of the class.
          if src[i] == "^"
            out << "^"
            i += 1
          end
          if src[i] == "]"
            out << "]"
            i += 1
          end
          next
        end
        in_class = false if in_class && c == "]"
        out << c
        i += 1
      end
      out
    end

    def self.set_match(md)
      @last_match = md
    end

    def self.cap(n)
      @last_match ? @last_match[n] : nil
    end

    def self.prematch
      @last_match ? @last_match.pre_match : nil
    end

    def self.postmatch
      @last_match ? @last_match.post_match : nil
    end

    def self.named_caps
      h = {}
      return h unless @last_match
      @last_match.regexp.names.each do |name|
        v = @last_match[name]
        h[name] = v unless v.nil?
      end
      h
    end

    def self.match?(s, re)
      md = re.match(str(s))
      @last_match = md if md
      !md.nil?
    end

    # m// in list context: the groups, or every match with /g.
    def self.match_list(s, re, global)
      s = str(s)
      unless global
        md = re.match(s)
        return [] unless md
        @last_match = md
        return md.size > 1 ? md.to_a[1..-1] : [1]
      end
      out = []
      pos = 0
      while pos <= s.size
        md = re.match(s, pos)
        break unless md
        @last_match = md
        if md.size > 1
          md.to_a[1..-1].each { |g| out << g }
        else
          out << md[0]
        end
        pos = md.end(0) == md.begin(0) ? md.end(0) + 1 : md.end(0)
      end
      out
    end

    # pos SCALAR: where the last m//g on that string left off, or undef.
    def self.pos(s)
      (@pos ||= {})[str(s)]
    end

    # m//g in scalar context: each call goes on from where the last match
    # on the same string ended (pos), and fails once at the end.
    def self.match_g?(s, re)
      s = str(s)
      @pos ||= {}
      pos = @pos[s] || 0
      md = pos <= s.size ? re.match(s, pos) : nil
      unless md
        @pos.delete(s)
        return false
      end
      @last_match = md
      @pos[s] = md.end(0) == md.begin(0) ? md.end(0) + 1 : md.end(0)
      true
    end

    # s///: [new_string, count]. The block computes each replacement with
    # $1... set to that match.
    def self.subst(s, re, global)
      s = str(s)
      out = ""
      pos = 0
      count = 0
      while pos <= s.size
        md = re.match(s, pos)
        break unless md
        @last_match = md
        out += s[pos...md.begin(0)]
        out += str(yield)
        count += 1
        if md.end(0) == md.begin(0)
          out += s[md.end(0)] || ""
          pos = md.end(0) + 1
        else
          pos = md.end(0)
        end
        break unless global
      end
      out += s[pos..-1] || "" if pos <= s.size
      [count == 0 ? s : out, count]
    end

    def self.tr_expand(spec)
      out = []
      i = 0
      while i < spec.size
        c = spec[i]
        if c == "\\" && i + 1 < spec.size
          e = spec[i + 1]
          out << ({ "n" => "\n", "t" => "\t", "\\" => "\\", "-" => "-" }[e] || e)
          i += 2
        elsif spec[i + 1] == "-" && i + 2 < spec.size
          (c.ord..spec[i + 2].ord).each { |o| out << o.chr }
          i += 3
        else
          out << c
          i += 1
        end
      end
      out
    end

    # tr///: [new_string, count]; flags d (delete), r (return new), c, s.
    def self.tr(s, from, to, flags)
      s = str(s)
      f = tr_expand(from)
      t = tr_expand(to)
      t = f.dup if t.empty? && !flags.include?("d")
      out = ""
      count = 0
      last = nil
      s.each_char do |ch|
        idx = f.index(ch)
        hit = flags.include?("c") ? idx.nil? : !idx.nil?
        unless hit
          out += ch
          last = nil
          next
        end
        count += 1
        r = if flags.include?("c")
              t.empty? ? (flags.include?("d") ? nil : ch) : t[-1]
            elsif idx < t.size
              t[idx]
            elsif flags.include?("d")
              nil
            else
              t[-1]
            end
        next if r.nil?
        next if flags.include?("s") && last == r
        out += r
        last = r
      end
      [out, count]
    end

    # split: ' ' is awk mode, an empty pattern splits characters, groups in
    # the pattern are kept, and trailing empty fields go unless a limit
    # says otherwise.
    def self.split(re, s, limit)
      s = str(s)
      limit = num(limit).to_i
      if re == " "
        s = s.lstrip
        re = Regexp.new("\\s+")
      end
      return [] if s.empty?
      out = []
      pos = 0
      search = 0
      while limit <= 0 || out.size < limit - 1
        md = re.match(s, search)
        break unless md
        if md.end(0) == md.begin(0)
          break if md.begin(0) >= s.size
          if md.begin(0) == 0
            search = 1
            next
          end
        end
        if md.end(0) == 0
          search = 1
          next
        end
        out << s[pos...md.begin(0)]
        md.to_a[1..-1].each { |g| out << g } if md.size > 1
        pos = md.end(0)
        search = md.end(0) == md.begin(0) ? pos + 1 : pos
        break if search > s.size
      end
      out << s[pos..-1]
      out.pop while limit <= 0 && !out.empty? && (out[-1].nil? || out[-1] == "")
      out
    end
  end
end

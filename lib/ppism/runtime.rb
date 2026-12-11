module Ppism
  # Perl's value semantics on top of Ruby values. The Emitter calls these only
  # where it cannot prove both sides are numbers; plain Ruby is emitted
  # otherwise, so the generated code stays readable and AOT-friendly.
  #
  # undef is nil. Perl's "true" is 1 and "false" is "" (bool_val).
  module Runtime
    # A list a sub returned with `return (a, b)`. In scalar context Perl takes
    # its last element, while a returned array (`return @x`) gives its size.
    class ListValue < Array
    end

    # Perl keeps integers while they fit in an IV or UV and goes to a
    # double past that; Ruby would grow a Bignum instead.
    # The upper bound is 2**64 as a Float: picoruby has no bigint, so the
    # Integer UV_MAX would not even load there.
    IV_MIN = -9223372036854775808
    UV_LIMIT = 18446744073709551616.0

    HALF_IV = 4611686018427387904

    def self.int_fix(v)
      return v.to_f if v.is_a?(Integer) && (v >= UV_LIMIT || v < IV_MIN)
      v
    end

    # Without bigint an Integer result past 64 bits raises RangeError; Perl
    # goes to a double instead.
    def self.int_op(a, b)
      int_fix(yield(a, b))
    rescue RangeError
      yield(a.to_f, b.to_f)
    end

    # A Perl UV above IV_MAX. Kept as value = q * 10 + r so that it fits in
    # signed 64-bit Integers, since picoruby has no bigint.
    class Uv
      attr_reader :q, :r

      # 2**63 and 2**64 - 1, split the same way.
      LOW_Q = 922337203685477580
      LOW_R = 8
      HIGH_Q = 1844674407370955161
      HIGH_R = 5

      def initialize(q, r)
        @q = q
        @r = r
      end

      def self.from_int(i) = new(i / 10, i % 10)

      # Integer below 2**63, Uv up to 2**64 - 1, nil past that.
      def plus(k)
        t = @r + k % 10
        q = @q + k / 10 + t / 10
        r = t % 10
        return q * 10 + r if q < LOW_Q || (q == LOW_Q && r < LOW_R)
        return nil if q > HIGH_Q || (q == HIGH_Q && r > HIGH_R)
        Uv.new(q, r)
      end

      def to_f = @q * 10.0 + @r

      def ==(other) = other.is_a?(Uv) && other.q == @q && other.r == @r
      def to_s = "#{@q}#{@r}"
    end

    def self.uv_add(a, b)
      a, b = b, a if b.is_a?(Uv)
      if a.is_a?(Uv) && b.is_a?(Integer)
        a.plus(b) || a.to_f + b
      elsif a.is_a?(Integer) && b.is_a?(Integer) && a >= 0 && b >= 0
        Uv.from_int(a).plus(b) || a.to_f + b
      else
        a.to_f + b.to_f
      end
    end

    def self.list_ret(*items)
      ListValue.new(flatten_list(*items))
    end

    def self.scalar_of(v)
      return v.last if v.is_a?(ListValue)
      return v.size if v.is_a?(Array)
      v
    end

    def self.list_of(v)
      v.is_a?(Array) ? v : [v]
    end

    # A reference in numeric context is its address: two references to the
    # same thing are ==.
    def self.num(v)
      case v
      when Integer, Float then v
      when Uv then v.to_f
      when nil, false then 0
      when true then 1
      when String then parse_number(v)
      when Ref then v.target.object_id
      when ScalarRef, Proc then v.object_id
      else 0
      end
    end

    # Reads the longest leading number, as Perl does with "3abc" or " 2.5x".
    # Hand-rolled because PicoRuby has no Regexp to rely on.
    def self.parse_number(s)
      i = 0
      i += 1 while i < s.size && (s[i] == " " || s[i] == "\t" || s[i] == "\n")
      start = i
      i += 1 if i < s.size && (s[i] == "-" || s[i] == "+")
      digits_start = i
      i += 1 while i < s.size && digit?(s[i])
      float = false
      if i < s.size && s[i] == "." && i + 1 <= s.size
        j = i + 1
        j += 1 while j < s.size && digit?(s[j])
        if j > i + 1 || i > digits_start
          float = true
          i = j
        end
      end
      return 0 if i == digits_start
      if i < s.size && (s[i] == "e" || s[i] == "E")
        j = i + 1
        j += 1 if j < s.size && (s[j] == "-" || s[j] == "+")
        if j < s.size && digit?(s[j])
          j += 1 while j < s.size && digit?(s[j])
          float = true
          i = j
        end
      end
      text = s[start...i]
      float ? text.to_f : text.to_i
    end

    def self.digit?(c)
      c >= "0" && c <= "9"
    end

    def self.str(v)
      case v
      when String then v
      when nil then ""
      when Integer then v.to_s
      when Float then float_str(v)
      when Uv then v.to_s
      when true then "1"
      when false then ""
      when Ref, ScalarRef then ref_str(v)
      when Proc then format("CODE(0x%x)", v.object_id)
      when Qr then v.to_s
      else v.to_s
      end
    end

    def self.ref_str(v)
      addr = format("(0x%x)", num(v))
      v.blessed ? "#{v.blessed}=#{v.kind}#{addr}" : "#{v.kind}#{addr}"
    end

    def self.float_str(f)
      return (f > 0 ? "Inf" : "-Inf") if f.infinite?
      return "NaN" if f.nan?
      format("%.15g", f)
    end

    # "@a" in a string joins with a space ($" in Perl).
    def self.interp_array(ary)
      return "" if ary.nil?
      ary.map { |v| str(v) }.join($ppism_listsep.nil? ? " " : str($ppism_listsep))
    end

    def self.truthy?(v)
      case v
      when nil, false then false
      when String then !(v == "" || v == "0")
      when Integer, Float then v != 0
      else true
      end
    end

    def self.bool_val(b)
      b ? 1 : ""
    end

    def self.add(a, b)
      # Integer + Integer first: inference hands every sum of two integer
      # variables here, so this is the hot path (fib's return). Below 2**62
      # each, the sum cannot overflow, and no rescue is set up: under
      # spinel's AOT a rescue costs a setjmp per call.
      if a.is_a?(Integer) && b.is_a?(Integer)
        return a + b if a < HALF_IV && a > -HALF_IV && b < HALF_IV && b > -HALF_IV
        begin
          return int_fix(a + b)
        rescue RangeError
          return uv_add(a, b)
        end
      end
      x = int_num(a)
      y = int_num(b)
      return uv_add(x, y) if x.is_a?(Uv) || y.is_a?(Uv)
      return x + y unless x.is_a?(Integer) && y.is_a?(Integer)
      begin
        int_fix(x + y)
      rescue RangeError
        uv_add(x, y)
      end
    end

    def self.sub(a, b)
      x = int_num(a)
      y = int_num(b)
      if x.is_a?(Uv) || y.is_a?(Uv)
        return y.is_a?(Integer) && y > IV_MIN ? uv_add(x, -y) : x.to_f - y.to_f
      end
      int_op(x, y) { |p, q| p - q }
    end

    # num, except that a Uv stays exact for add and sub.
    def self.int_num(v) = v.is_a?(Uv) ? v : num(v)
    def self.mul(a, b) = int_op(num(a), num(b)) { |x, y| x * y }

    def self.div(a, b)
      x = num(a)
      y = num(b)
      raise "Illegal division by zero" if y == 0
      if x.is_a?(Integer) && y.is_a?(Integer) && x % y == 0
        x / y
      else
        x.to_f / y
      end
    end

    # Perl's % works on integers and takes the sign of the right operand,
    # which is what Ruby's Integer#% already does.
    def self.mod(a, b)
      y = num(b).to_i
      raise "Illegal modulus zero" if y == 0
      num(a).to_i % y
    end

    # Under `use integer` the operands lose their fraction and / and %
    # truncate toward zero, as C does.
    def self.iv(v)
      n = num(v)
      n.is_a?(Integer) ? n : n.to_i
    end

    def self.iadd(a, b) = add(iv(a), iv(b))
    def self.isub(a, b) = sub(iv(a), iv(b))
    def self.imul(a, b) = mul(iv(a), iv(b))

    def self.idiv(a, b)
      x = iv(a)
      y = iv(b)
      raise "Illegal division by zero" if y == 0
      q = x.abs / y.abs
      (x < 0) == (y < 0) ? q : -q
    end

    def self.imod(a, b)
      x = iv(a)
      y = iv(b)
      raise "Illegal modulus zero" if y == 0
      x - y * idiv(x, y)
    end

    # Perl computes ** as a double (2**52 prints 4.5035996273705e+15); a
    # whole result still prints without a fraction.
    def self.pow(a, b)
      num(a).to_f ** num(b)
    end

    # -"foo" is "-foo" and -"-foo" is "+foo": a string that does not look
    # like a number gets its sign flipped as text.
    def self.neg(a)
      if a.is_a?(String) && !a.empty? && !looks_like_number?(a)
        return "+" + a[1..-1] if a[0] == "-"
        return "-" + a[1..-1] if a[0] == "+"
        return "-" + a if letter?(a[0]) || a[0] == "_"
      end
      int_op(0, num(a)) { |x, y| x - y }
    end

    def self.looks_like_number?(s)
      t = s.strip
      return false if t.empty?
      i = 0
      i += 1 if t[0] == "-" || t[0] == "+"
      digit?(t[i] || "") || (t[i] == "." && digit?(t[i + 1] || ""))
    end

    def self.concat(a, b)
      str(a) + str(b)
    end

    def self.repeat(s, n)
      n = num(n).to_i
      n > 0 ? str(s) * n : ""
    end

    def self.num_eq(a, b) = num(a) == num(b)
    def self.num_ne(a, b) = num(a) != num(b)
    def self.num_lt(a, b) = num(a) < num(b)
    def self.num_gt(a, b) = num(a) > num(b)
    def self.num_le(a, b) = num(a) <= num(b)
    def self.num_ge(a, b) = num(a) >= num(b)
    def self.num_cmp(a, b) = num(a) <=> num(b)

    def self.str_eq(a, b) = str(a) == str(b)
    def self.str_ne(a, b) = str(a) != str(b)
    def self.str_lt(a, b) = str(a) < str(b)
    def self.str_gt(a, b) = str(a) > str(b)
    def self.str_le(a, b) = str(a) <= str(b)
    def self.str_ge(a, b) = str(a) >= str(b)
    def self.str_cmp(a, b) = str(a) <=> str(b)

    def self.print(*items)
      out(out_text(items))
      1
    end

    def self.say(*items)
      out(out_text(items + ["\n"]))
      1
    end

    CONVERSIONS = "csdiuoxXbBeEfgG"

    # Ruby's format would print 0.1+0.2 in full and reject "42abc" for %d;
    # Perl converts each argument as the conversion asks.
    def self.sprintf(fmt, *items)
      fmt = str(fmt)
      args = flatten_list(*items)
      all_args = args.dup
      out = ""
      i = 0
      while i < fmt.size
        c = fmt[i]
        if c != "%"
          out += c
          i += 1
          next
        end
        j = i + 1
        j += 1 while j < fmt.size && !CONVERSIONS.include?(fmt[j]) && fmt[j] != "%"
        if j >= fmt.size || fmt[j] == "%"
          out += "%"
          i = j + 1
          next
        end
        spec = fmt[i..j]
        conv = fmt[j]
        while spec.include?("*")
          w = num(args.shift).to_i
          spec = spec.sub("*", w.to_s)
        end
        k = 1
        k += 1 while k < spec.size && digit?(spec[k])
        if k > 1 && spec[k] == "$"
          v = all_args[spec[1...k].to_i - 1]
          spec = "%" + spec[(k + 1)..-1]
        else
          v = args.shift
        end
        out += case conv
               when "s" then format(spec, str(v))
               when "c" then format(spec, num(v).to_i)
               when "d", "i", "u" then format(spec.sub(conv, "d"), num(v).to_i)
               when "o", "x", "X", "b", "B" then format(spec, num(v).to_i)
               else format(spec, num(v).to_f)
               end
        i = j + 1
      end
      out
    end

    def self.printf(fmt, *items)
      out(sprintf(fmt, *items))
      1
    end

    def self.join(sep, *items)
      flatten_list(*items).map { |v| str(v) }.join(str(sep))
    end

    def self.elem(ary, i)
      ary[num(i).to_i]
    end

    def self.set_elem(ary, i, v)
      i = num(i).to_i
      i += ary.size if i < 0
      ary[i] = v
    end

    def self.flatten_list(*items)
      out = []
      items.each do |v|
        if v.is_a?(Array)
          v.each { |x| out << x }
        else
          out << v
        end
      end
      out
    end

    def self.range(a, b)
      if a.is_a?(String) && !a.empty? && !looks_like_number?(a)
        out = []
        s = a
        limit = str(b)
        while out.size < 1_000_000
          out << s
          break if s == limit || s.size > limit.size
          s = string_succ(s)
        end
        out.pop if out[-1].size > limit.size
        return out
      end
      x = num(a).to_i
      y = num(b).to_i
      out = []
      while x <= y
        out << x
        x += 1
      end
      out
    end

    def self.sort(ary)
      ary.sort { |a, b| str(a) <=> str(b) }
    end
  end
end

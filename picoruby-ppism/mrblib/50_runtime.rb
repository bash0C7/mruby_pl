module Ppism
  # Perl's value semantics on top of Ruby values. The Emitter calls these only
  # where it cannot prove both sides are numbers; plain Ruby is emitted
  # otherwise, so the generated code stays readable and AOT-friendly.
  #
  # undef is nil. Perl's "true" is 1 and "false" is "" (bool_val).
  module Runtime
    def self.num(v)
      case v
      when Integer, Float then v
      when nil, false then 0
      when true then 1
      when String then parse_number(v)
      else 0
      end
    end

    # Reads the longest leading number, as Perl does with "3abc" or " 2.5x".
    # Hand-rolled because mrblib cannot rely on Regexp.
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
      when true then "1"
      when false then ""
      else v.to_s
      end
    end

    def self.float_str(f)
      return (f > 0 ? "Inf" : "-Inf") if f.infinite?
      return "NaN" if f.nan?
      format("%.15g", f)
    end

    # "@a" in a string joins with a space ($" in Perl).
    def self.interp_array(ary)
      ary.map { |v| str(v) }.join(" ")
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

    def self.add(a, b) = num(a) + num(b)
    def self.sub(a, b) = num(a) - num(b)
    def self.mul(a, b) = num(a) * num(b)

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

    # Ruby gives a Rational for an integer raised to a negative integer;
    # Perl gives a float.
    def self.pow(a, b)
      x = num(a)
      y = num(b)
      return x.to_f ** y if y.is_a?(Integer) && y < 0
      x ** y
    end

    def self.neg(a) = -num(a)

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
      Kernel.print(items.map { |v| str(v) }.join)
      1
    end

    def self.say(*items)
      Kernel.print(items.map { |v| str(v) }.join + "\n")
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

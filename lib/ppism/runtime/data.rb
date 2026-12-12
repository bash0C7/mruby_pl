module Ppism
  # References, hashes, lists and the builtins over them.
  module Runtime
    # A reference to an Array or a Hash; the target is shared, so writes
    # through any reference reach the same container. bless sets the class.
    class Ref
      attr_reader :target
      attr_accessor :blessed

      def initialize(target)
        @target = target
        @blessed = nil
      end

      def kind
        return "ARRAY" if @target.is_a?(Array)
        return "HASH" if @target.is_a?(Hash)
        "SCALAR"
      end
    end

    # \$x: a getter and a setter closed over the variable.
    class ScalarRef
      attr_accessor :blessed

      def initialize(getter, setter)
        @getter = getter
        @setter = setter
        @blessed = nil
      end

      def get
        @getter.call
      end

      def set(v)
        raise Die.new("Modification of a read-only value attempted") unless @setter
        @setter.call(v)
        v
      end

      def kind
        get.is_a?(Ref) || get.is_a?(ScalarRef) ? "REF" : "SCALAR"
      end
    end

    def self.aref(v)
      return v.target if v.is_a?(Ref) && v.target.is_a?(Array)
      return [] if v.nil?
      raise Die.new("Not an ARRAY reference")
    end

    def self.href(v)
      return v.target if v.is_a?(Ref) && v.target.is_a?(Hash)
      return {} if v.nil?
      raise Die.new("Not a HASH reference")
    end

    def self.sref(v)
      return v if v.is_a?(ScalarRef)
      raise Die.new("Not a SCALAR reference")
    end

    # Autovivification: undef in a place used as a reference becomes one.
    def self.ensure_ref(v, kind)
      return v unless v.nil?
      Ref.new(kind == :array ? [] : {})
    end

    def self.hviv(h, k, kind)
      k = key(k) unless k.is_a?(String)
      v = h[k]
      return v unless v.nil?
      h[k] = ensure_ref(nil, kind)
      h[k]
    end

    def self.aviv(ary, i, kind)
      i = num(i).to_i
      at = i < 0 ? i + ary.size : i
      raise Die.new("Modification of non-creatable array value attempted, subscript #{i}") if at < 0
      v = ary[at]
      return v unless v.nil?
      ary[at] = ensure_ref(nil, kind)
    end

    def self.key(k)
      str(k)
    end

    # $h{1, 2}: the keys joined with $; (perl's multi-dimensional hash).
    def self.multi_key(ks)
      ks.map { |k| str(k) }.join(str($ppism_subsep))
    end

    def self.hget(h, k)
      h[k.is_a?(String) ? k : key(k)]
    end

    def self.hset(h, k, v)
      h[k.is_a?(String) ? k : key(k)] = v
    end

    def self.hash_from(list)
      h = {}
      i = 0
      while i < list.size
        h[key(list[i])] = list[i + 1]
        i += 2
      end
      h
    end

    # A hash under tie: Perl sends every element operation to the tied
    # object's class. The emitted Ruby works on hashes through these methods
    # only ([], []=, key?, delete, keys, each, size), so a Hash whose methods
    # make those calls stands in for the tied variable. Assigning a whole new
    # list to the variable (%h = (...)) replaces it instead of calling CLEAR
    # and STORE: Ruby → Perl's helpers, the reason this exists, never do that.
    class TiedHash < Hash
      attr_reader :tied_object

      def initialize(tied_object)
        super()
        @tied_object = tied_object
      end

      def [](k) = Runtime.scalar_of(Runtime.call_method(@tied_object, "FETCH", k))

      def []=(k, v)
        Runtime.call_method(@tied_object, "STORE", k, v)
        v
      end

      def key?(k) = Runtime.truthy?(Runtime.scalar_of(Runtime.call_method(@tied_object, "EXISTS", k)))
      def has_key?(k) = key?(k)
      def include?(k) = key?(k)
      def delete(k) = Runtime.scalar_of(Runtime.call_method(@tied_object, "DELETE", k))

      def keys
        out = []
        k = Runtime.scalar_of(Runtime.call_method(@tied_object, "FIRSTKEY"))
        until k.nil?
          out << k
          k = Runtime.scalar_of(Runtime.call_method(@tied_object, "NEXTKEY", k))
        end
        out
      end

      def values = keys.map { |k| self[k] }

      def each
        keys.each { |k| yield k, self[k] }
        self
      end

      def each_pair(&blk) = each(&blk)
      def size = keys.size
      def length = size
      def empty? = size == 0

      def clear
        Runtime.call_method(@tied_object, "CLEAR")
        self
      end
    end

    def self.tie_hash(klass, *args)
      TiedHash.new(scalar_of(call_method(klass, "TIEHASH", *args)))
    end

    def self.hash_list(h)
      out = []
      h.each { |k, v| out << k << v }
      out
    end

    def self.replace_array(ary, list)
      ary.replace(list.dup)
    end

    def self.replace_hash(h, list)
      h.replace(hash_from(list))
    end

    # keys @array / values @array (5.12): indexes as keys.
    def self.array_as_hash(ary)
      h = {}
      ary.each_with_index { |v, i| h[i] = v }
      h
    end

    def self.exists_elem(ary, i)
      i = num(i).to_i
      i += ary.size if i < 0
      i >= 0 && i < ary.size
    end

    def self.delete_elem(ary, i)
      i = num(i).to_i
      i += ary.size if i < 0
      return nil unless i >= 0 && i < ary.size
      v = ary[i]
      if i == ary.size - 1
        ary.pop
      else
        ary[i] = nil
      end
      v
    end

    def self.kv_slice(h, keys)
      out = []
      keys.each do |k|
        k = key(k)
        out << k << h[k] if h.key?(k)
      end
      out
    end

    def self.kv_slice_index(ary, idx)
      out = []
      idx.each { |i| out << i << elem(ary, i) }
      out
    end

    # builtin:: functions (5.36).
    def self.bi_true(*) = 1
    def self.bi_false(*) = ""
    def self.bi_is_bool(v) = bool_val(v == 1 || v == "")
    def self.bi_trim(v) = str(v).strip
    def self.bi_ceil(v)
      n = num(v)
      n.is_a?(Integer) ? n : n.ceil
    end
    def self.bi_floor(v)
      n = num(v)
      n.is_a?(Integer) ? n : n.floor
    end
    def self.bi_blessed(v)
      (v.is_a?(Ref) || v.is_a?(ScalarRef)) ? v.blessed : nil
    end
    def self.bi_reftype(v)
      case v
      when Ref, ScalarRef then v.kind
      when Proc then "CODE"
      else nil
      end
    end
    def self.bi_refaddr(v) = (v.is_a?(Ref) || v.is_a?(ScalarRef) || v.is_a?(Proc)) ? num(v) : nil
    def self.bi_indexed(*items)
      out = []
      items.each_with_index { |v, i| out << i << v }
      ListValue.new(out)
    end
    def self.bi_weaken(*) = nil
    def self.bi_unweaken(*) = nil
    def self.bi_is_weak(*) = ""
    def self.bi_stringify(v) = str(v)
    def self.bi_created_as_string(v) = bool_val(v.is_a?(String))
    def self.bi_created_as_number(v) = bool_val(v.is_a?(Integer) || v.is_a?(Float))

    def self.lslice(list, idx)
      idx.map { |i| list[num(i).to_i] }
    end

    def self.list_repeat(list, n)
      n = num(n).to_i
      out = []
      n.times { list.each { |v| out << v } }
      out
    end

    def self.push(ary, *items)
      items.each { |v| ary << v }
      ary.size
    end

    def self.unshift(ary, *items)
      ary.unshift(*items)
      ary.size
    end

    def self.splice(ary, offset = 0, length = nil, *items)
      off = num(offset).to_i
      off += ary.size if off < 0
      off = ary.size if off > ary.size
      len = length.nil? ? ary.size - off : num(length).to_i
      len = ary.size - off + len if len < 0
      len = 0 if len < 0
      removed = ary[off, len] || []
      ary[off, len] = items
      ListValue.new(removed)
    end

    # each %h hands out one pair per call and an empty list at the end.
    def self.each_pair(h)
      @each_pos ||= {}
      pos = @each_pos[h.object_id] || 0
      keys = h.keys
      if pos >= keys.size
        @each_pos.delete(h.object_id)
        return ListValue.new([])
      end
      @each_pos[h.object_id] = pos + 1
      ListValue.new([keys[pos], h[keys[pos]]])
    end

    # foreach over $_: the element is aliased (written back after the body)
    # and $_ is restored when the loop ends, as Perl localizes it.
    def self.each_topic(ary)
      saved = $ppism_topic
      i = 0
      while i < ary.size
        $ppism_topic = ary[i]
        yield
        ary[i] = $ppism_topic if i < ary.size
        i += 1
      end
      ary
    ensure
      $ppism_topic = saved
    end

    # each_topic for any global loop variable, reached through get and set.
    def self.each_global(ary, get, set)
      saved = get.call
      i = 0
      while i < ary.size
        set.call(ary[i])
        yield
        ary[i] = get.call if i < ary.size
        i += 1
      end
      ary
    ensure
      set.call(saved)
    end

    def self.map(list)
      saved = $ppism_topic
      out = []
      list.each do |v|
        $ppism_topic = v
        r = yield
        if r.is_a?(Array)
          r.each { |x| out << x }
        else
          out << r
        end
      end
      out
    ensure
      $ppism_topic = saved
    end

    def self.grep(list)
      saved = $ppism_topic
      out = []
      list.each do |v|
        $ppism_topic = v
        out << v if yield
      end
      out
    ensure
      $ppism_topic = saved
    end

    # sort { $a <=> $b }: $a and $b are the package globals the block reads.
    def self.sort_by_block(list)
      sa = $a
      sb = $b
      list.sort do |x, y|
        $a = x
        $b = y
        num(yield).to_i
      end
    ensure
      $a = sa
      $b = sb
    end

    def self.lu_first(list)
      saved = $ppism_topic
      list.each do |v|
        $ppism_topic = v
        return v if yield
      end
      nil
    ensure
      $ppism_topic = saved
    end

    def self.lu_any(list)
      saved = $ppism_topic
      list.each do |v|
        $ppism_topic = v
        return true if yield
      end
      false
    ensure
      $ppism_topic = saved
    end

    def self.lu_all(list)
      saved = $ppism_topic
      list.each do |v|
        $ppism_topic = v
        return false unless yield
      end
      true
    ensure
      $ppism_topic = saved
    end

    def self.lu_reduce(list)
      return nil if list.empty?
      sa = $a
      sb = $b
      acc = list[0]
      list[1..-1].each do |v|
        $a = acc
        $b = v
        acc = yield
      end
      acc
    ensure
      $a = sa
      $b = sb
    end

    def self.lu_sum(list)
      return nil if list.empty?
      list.inject(0) { |s, v| add(s, v) }
    end

    def self.lu_sum0(list)
      list.inject(0) { |s, v| add(s, v) }
    end

    def self.lu_product(list)
      list.inject(1) { |s, v| mul(s, v) }
    end

    def self.lu_max(list)
      list.empty? ? nil : list.max { |x, y| num(x) <=> num(y) }
    end

    def self.lu_min(list)
      list.empty? ? nil : list.min { |x, y| num(x) <=> num(y) }
    end

    def self.lu_maxstr(list)
      list.empty? ? nil : list.max { |x, y| str(x) <=> str(y) }
    end

    def self.lu_minstr(list)
      list.empty? ? nil : list.min { |x, y| str(x) <=> str(y) }
    end

    def self.lu_uniq(list)
      seen = {}
      list.select do |v|
        k = str(v)
        next false if seen[k]
        seen[k] = true
      end
    end

    def self.lu_shuffle(list)
      list.shuffle
    end

    # ---- numbers and strings --------------------------------------------

    # Perl's magic ++: "az" -> "ba", "Zz" -> "AAa", "a9" -> "b0".
    def self.incr(v)
      if v.is_a?(String) && !v.empty? && magic_string?(v)
        return string_succ(v)
      end
      add(v, 1)
    end

    def self.magic_string?(s)
      i = 0
      i += 1 while i < s.size && letter?(s[i])
      i += 1 while i < s.size && s[i] >= "0" && s[i] <= "9"
      i == s.size && !(s[0] >= "0" && s[0] <= "9")
    end

    def self.letter?(c)
      (c >= "a" && c <= "z") || (c >= "A" && c <= "Z")
    end

    def self.string_succ(s)
      chars = s.split("")
      i = chars.size - 1
      while i >= 0
        c = chars[i]
        if c == "z"
          chars[i] = "a"
        elsif c == "Z"
          chars[i] = "A"
        elsif c == "9"
          chars[i] = "0"
        else
          chars[i] = (c.ord + 1).chr
          return chars.join
        end
        i -= 1
      end
      first = s[0]
      lead = first >= "0" && first <= "9" ? "1" : (first >= "a" && first <= "z" ? "a" : "A")
      lead + chars.join
    end

    def self.uv(v)
      num(v).to_i
    end

    def self.bor(a, b) = uv(a) | uv(b)
    def self.band(a, b) = uv(a) & uv(b)
    def self.bxor(a, b) = uv(a) ^ uv(b)
    def self.shl(a, b) = int_op(uv(a), uv(b)) { |x, y| x << y }
    def self.shr(a, b) = uv(a) >> uv(b)
    def self.bnot(a) = ~uv(a)

    def self.int(v)
      n = num(v)
      return n if n.is_a?(Integer)
      return n if n.nan? || n.infinite?
      n.to_i
    end

    def self.sqrt(v) = Math.sqrt(num(v).to_f)
    def self.exp(v) = Math.exp(num(v).to_f)
    def self.log(v)
      x = num(v).to_f
      raise Die.new("Can't take log of #{str(v)}") if x <= 0
      Math.log(x)
    end
    def self.sin(v) = Math.sin(num(v).to_f)
    def self.cos(v) = Math.cos(num(v).to_f)
    def self.atan2(y, x) = Math.atan2(num(y).to_f, num(x).to_f)

    def self.hex(v)
      s = str(v)
      s = s[2..-1] if s.start_with?("0x") || s.start_with?("0X")
      s.delete("_").to_i(16)
    end

    def self.oct(v)
      s = str(v).strip.delete("_")
      return s[2..-1].to_i(16) if s.start_with?("0x") || s.start_with?("0X")
      return s[2..-1].to_i(2) if s.start_with?("0b") || s.start_with?("0B")
      return s[2..-1].to_i(8) if s.start_with?("0o")
      s.to_i(8)
    end

    def self.chr(v) = num(v).to_i.chr
    def self.ord(v)
      s = str(v)
      s.empty? ? 0 : s[0].ord
    end

    def self.rand(n = 1)
      n = num(n)
      n = 1 if n == 0
      Kernel.rand * n
    end

    def self.srand(seed = nil)
      seed = seed.nil? ? 42 : num(seed).to_i
      Kernel.srand(seed)
      seed
    end

    def self.time
      Time.now.to_i
    end

    def self.length(v)
      v.nil? ? nil : str(v).size
    end

    def self.ucfirst(v)
      s = str(v)
      s.empty? ? s : s[0].upcase + s[1..-1]
    end

    def self.lcfirst(v)
      s = str(v)
      s.empty? ? s : s[0].downcase + s[1..-1]
    end

    def self.quotemeta(v)
      out = ""
      str(v).each_char do |c|
        out += letter?(c) || (c >= "0" && c <= "9") || c == "_" ? c : "\\" + c
      end
      out
    end

    def self.scalar_reverse(list)
      list.map { |v| str(v) }.join.reverse
    end

    def self.substr(s, off, len = nil)
      s = str(s)
      off = num(off).to_i
      off += s.size if off < 0
      return nil if off < 0 || off > s.size
      return s[off..-1] if len.nil?
      len = num(len).to_i
      len = s.size - off + len if len < 0
      len = 0 if len < 0
      s[off, len] || ""
    end

    # 4-arg substr and substr() = v: the new string; last_substr holds the
    # part that was replaced, which 4-arg substr returns.
    def self.substr_replace(s, off, len, repl)
      s = str(s)
      off = num(off).to_i
      off += s.size if off < 0
      len = len.nil? ? s.size - off : num(len).to_i
      len = s.size - off + len if len < 0
      @last_substr = s[off, len] || ""
      s[0, off] + str(repl) + (s[(off + len)..-1] || "")
    end

    def self.last_substr
      @last_substr
    end

    def self.index(s, t, pos = nil)
      s = str(s)
      p = pos.nil? ? 0 : num(pos).to_i
      p = 0 if p < 0
      r = s.index(str(t), p)
      r.nil? ? -1 : r
    end

    def self.rindex(s, t, pos = nil)
      s = str(s)
      r = pos.nil? ? s.rindex(str(t)) : s.rindex(str(t), num(pos).to_i)
      r.nil? ? -1 : r
    end

    # [new_value, count] for chomp / chop on a variable.
    def self.chomp_split(v)
      return [v, 0] if v.nil?
      s = str(v)
      s.end_with?("\n") ? [s[0...-1], 1] : [s, 0]
    end

    def self.chop_split(v)
      s = str(v)
      s.empty? ? [s, ""] : [s[0...-1], s[-1]]
    end

    def self.chomp_count(v)
      chomp_split(v)[1]
    end

    def self.chop_count(v)
      chop_split(v)[1]
    end
  end
end

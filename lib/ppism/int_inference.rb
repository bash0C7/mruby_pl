module Ppism
  # Pass 2: which variables only ever hold integers. Starts from every
  # assigned scalar and drops a variable when one of its assignments is not
  # provably an integer, until nothing changes.
  class IntInference
    SAFE_INT = 4503599627370496

    # alias_call says whether a call's callee writes to @_, which can put
    # anything into the variables passed.
    def initialize(tree, undeclared = {}, alias_call = nil)
      @tree = tree
      @undeclared = undeclared
      @alias_call = alias_call
    end

    # Besides variable names, the result holds "param SUB K" when every call
    # of SUB passes an integer as argument K, and "ret SUB" when every value
    # SUB returns is an integer.
    def int_vars
      @assigns = {}
      @poisoned = {}
      @undeclared.each_key { |k| @poisoned[k] = true }
      @subs = {}
      @calls = {}
      @no_infer = {}
      find_subs(@tree)
      collect(@tree)
      ints = {}
      @assigns.each_key { |k| ints[k] = true unless @poisoned[k] }
      @subs.each do |name, sub|
        next if @no_infer[name]
        sub[:params].each_index { |k| ints["param #{name} #{k}"] = true } if @calls[name]
        ints["ret #{name}"] = true if sub[:returns]
      end
      changed = true
      while changed
        changed = false
        ints.keys.each do |key|
          next if int_holds?(key, ints)
          ints.delete(key)
          changed = true
        end
      end
      ints
    end

    def int_holds?(key, ints)
      return @assigns[key].all? { |r| IntInference.int_expr?(r, ints) } unless key.include?(" ")
      kind, name, k = key.split(" ")
      if kind == "ret"
        @subs[name][:returns].all? { |r| IntInference.int_expr?(r, ints) }
      else
        k = k.to_i
        @calls[name].all? do |args|
          args.size > k && args[k] && IntInference.int_expr?(args[k], ints) &&
            args[0...k].all? { |a| single_value?(a, ints) }
        end
      end
    end

    # An argument that stays one element of @_ (no array or list call that
    # would shift the later positions).
    def single_value?(a, ints)
      return true if IntInference.int_expr?(a, ints)
      return a[2] == :scalar if a[0] == :var
      [:num, :str, :interp, :elem, :helem, :index, :hindex, :ref, :anon_array, :anon_hash].include?(a[0])
    end

    STEP = 2147483648

    def self.step?(e)
      e[0] == :num && e[1].is_a?(Integer) && e[1] < STEP && e[1] > -STEP
    end

    def self.int_expr?(e, ints)
      return false unless e.is_a?(Array)
      case e[0]
      # A literal near the 64-bit edge could overflow Ruby's raw +, which
      # raises without bigint; leave those to Runtime.add.
      when :num then e[1].is_a?(Integer) && e[1] < SAFE_INT && e[1] > -SAFE_INT
      when :var then e[2] == :scalar && ints[e[1]] ? true : false
      when :binop
        return false unless int_expr?(e[2], ints) && int_expr?(e[3], ints)
        # Not every sum of integers: raw + raises once it outgrows 64 bits,
        # where Perl carries on in a UV or NV. A small literal step takes
        # 2**32 runs to get there; two variables can double every run.
        case e[1]
        when "%" then true
        when "+", "-" then step?(e[2]) || step?(e[3])
        else false
        end
      when :unop then (e[1] == "-" || e[1] == "++" || e[1] == "--") && int_expr?(e[2], ints)
      when :postfix then int_expr?(e[2], ints)
      when :arylen then true
      when :assign then e[2][0] == :var && int_expr?(e[2], ints) && (e[1] == "=" ? int_expr?(e[3], ints) : true)
      when :param then ints["param #{e[1]} #{e[2]}"] ? true : false
      when :cond then int_expr?(e[2], ints) && int_expr?(e[3], ints)
      when :call
        if e[1] == "scalar"
          a = e[2][0]
          a && a[0] == :var && (a[2] == :array || a[2] == :hash)
        elsif e[1] == "length"
          !e[2].empty?
        else
          ints["ret #{e[1]}"] ? true : false
        end
      else false
      end
    end

    private

    # Each sub in main: its parameters (the leading `my $x = shift;`
    # statements, or `my (...) = @_;`) and every value it can return. A sub
    # that reaches @_ any other way keeps no parameters, since the positions
    # would no longer be known.
    def find_subs(n)
      return unless n.is_a?(Array)
      if n[0] == :sub && !n[1].include?("::")
        @no_infer[n[1]] = true if @subs[n[1]]
        stmts = n[2][1]
        params = []
        i = 0
        while i < stmts.size && (v = shift_param(stmts[i]))
          params << v
          i += 1
        end
        if params.empty? && stmts[0] && (vs = list_params(stmts[0]))
          params = vs
          i = 1
        end
        params = [] if stmts[i..-1].any? { |st| uses_args?(st) }
        @subs[n[1]] = { params: params, returns: sub_returns(stmts) }
        return
      end
      n.each { |c| find_subs(c) }
    end

    def shift_param(st)
      return nil unless st[0] == :assign && st[1] == "=" && st[2][0] == :my && st[2][1].size == 1
      v = st[2][1][0]
      v[2] == :scalar && st[3][0] == :call && st[3][1] == "shift" && st[3][2].empty? ? v[1] : nil
    end

    def list_params(st)
      return nil unless st[0] == :assign && st[1] == "=" && st[2][0] == :mylist
      return nil unless st[3][0] == :var && st[3][1] == "_args"
      st[2][1].all? { |v| v[2] == :scalar } ? st[2][1].map { |v| v[1] } : nil
    end

    def uses_args?(n)
      return false unless n.is_a?(Array)
      return false if n[0] == :sub || n[0] == :anon_sub
      return true if n[1] == "_args"
      return true if n[0] == :call && ["shift", "pop"].include?(n[1]) && n[2].empty?
      n.any? { |c| uses_args?(c) }
    end

    # nil when some return is not a plain value (a bare return, or the last
    # statement is a loop or a condition).
    def sub_returns(stmts)
      values = []
      return nil unless collect_returns(stmts, values)
      last = stmts[-1]
      return nil if last.nil?
      if last[0] != :return
        return nil if Emitter::NOT_VALUES.include?(last[0])
        values << last
      end
      values
    end

    def collect_returns(n, values)
      return true unless n.is_a?(Array)
      return true if n[0] == :sub || n[0] == :anon_sub
      if n[0] == :return
        return false if n[1].nil?
        values << n[1]
      end
      n.all? { |c| collect_returns(c, values) }
    end

    def add(name, rhs)
      (@assigns[name] ||= []) << rhs
    end

    def poison_target(t)
      return unless t.is_a?(Array)
      t = t[2] if t[0] == :assign
      if [:my, :our, :local, :state, :mylist].include?(t[0])
        t[1].each { |v| poison_target(v) }
      elsif t[0] == :var
        @poisoned[t[1]] = true
      end
    end

    def collect(n)
      return unless n.is_a?(Array)
      case n[0]
      when :sub
        saved = [@cur_sub, @cur_sub_name]
        @cur_sub = @subs[n[1]]
        @cur_sub_name = n[1]
        n.each { |c| collect(c) }
        @cur_sub, @cur_sub_name = saved
        return
      when :funcref then @no_infer[n[1]] = true
      when :method then @no_infer[n[2]] = true
      when :assign
        record_assign(n)
        return
      when :my, :mylist
        n[1].each { |v| @poisoned[v[1]] = true if v[2] == :scalar } if n.size == 3 && !@in_assign
      when :our, :state, :local
        n[1].each { |v| poison_target(v) }
      when :bind
        poison_target(n[2])
      when :ref
        poison_target(n[1])
      when :call
        (@calls[n[1]] ||= []) << n[2] if @subs[n[1]]
        if ["chomp", "chop", "open", "undef", "substr", "read"].include?(n[1]) && n[2][0]
          poison_target(n[2][0])
        end
        n[2].each { |a| poison_target(a) } if @alias_call && @alias_call.call(n)
      when :method
        n[3].each { |a| poison_target(a) } if @alias_call && @alias_call.call(n)
      when :foreach
        var = n[1][0] == :my ? n[1][1][0] : n[1]
        if n[1][0] == :mylist
          n[1][1].each { |v| poison_target(v) }
        else
          list = n[2]
          range = list[0] == :list && list[1].size == 1 && list[1][0][0] == :range ? list[1][0] : nil
          if range
            add(var[1], range[1])
            add(var[1], range[2])
          else
            @poisoned[var[1]] = true
          end
        end
      when :try
        poison_target(n[2])
      end
      n.each { |c| collect(c) }
    end

    def record_assign(n)
      op = n[1]
      lhs = n[2]
      rhs = n[3]
      targets = [:my, :mylist, :list, :our, :local, :state].include?(lhs[0]) ? lhs[1] : [lhs]
      single = lhs[0] != :mylist && lhs[0] != :list && targets.size == 1
      params = @cur_sub ? @cur_sub[:params] : []
      if lhs[0] == :mylist && rhs[0] == :var && rhs[1] == "_args" && !params.empty? &&
         targets.map { |t| t[1] } == params
        params.each_with_index { |v, k| add(v, [:param, @cur_sub_name, k]) }
        return
      end
      if single && targets[0][0] == :var && targets[0][2] == :scalar && lhs[0] != :local && lhs[0] != :state
        name = targets[0][1]
        if op == "=" && rhs[0] == :call && rhs[1] == "shift" && rhs[2].empty? && params.include?(name)
          add(name, [:param, @cur_sub_name, params.index(name)])
        elsif op == "="
          add(name, rhs)
        elsif ["+=", "-=", "*=", "%="].include?(op)
          add(name, [:binop, op[0...-1], targets[0], rhs, n[4]])
        else
          @poisoned[name] = true
        end
      else
        targets.each { |t| poison_target(t) }
      end
      @in_assign = true
      collect(rhs)
      collect(lhs) unless lhs[0] == :my || lhs[0] == :mylist
      @in_assign = false
    end
  end
end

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
      case a
      in [:var, _, kind, _] then kind == :scalar
      in [:num | :str | :interp | :elem | :helem | :index | :hindex | :ref | :anon_array | :anon_hash, *] then true
      else false
      end
    end

    STEP = 2147483648

    def self.step?(e)
      (e in [:num, Integer => v, _]) && v < STEP && v > -STEP
    end

    def self.int_expr?(e, ints)
      case e
      # A literal near the 64-bit edge could overflow Ruby's raw +, which
      # raises without bigint; leave those to Runtime.add.
      in [:num, Integer => v, _] then v < SAFE_INT && v > -SAFE_INT
      in [:var, name, :scalar, _] then ints[name] ? true : false
      in [:binop, op, left, right, _]
        return false unless int_expr?(left, ints) && int_expr?(right, ints)
        # Not every sum of integers: raw + raises once it outgrows 64 bits,
        # where Perl carries on in a UV or NV. A small literal step takes
        # 2**32 runs to get there; two variables can double every run.
        case op
        when "%" then true
        when "+", "-" then step?(left) || step?(right)
        else false
        end
      in [:unop, "-" | "++" | "--", operand, _] then int_expr?(operand, ints)
      in [:postfix, _, target, _] then int_expr?(target, ints)
      in [:arylen, *] then true
      in [:assign, op, [:var, *] => target, value, _] then int_expr?(target, ints) && (op == "=" ? int_expr?(value, ints) : true)
      # [:param, sub, k]: argument k of sub, made by record_assign (no line).
      in [:param, sub, k] then ints["param #{sub} #{k}"] ? true : false
      in [:cond, _, then_part, else_part, _] then int_expr?(then_part, ints) && int_expr?(else_part, ints)
      in [:call, "scalar", args, _] then (args in [[:var, _, :array | :hash, _], *])
      in [:call, "length", args, _] then !args.empty?
      in [:call, name, _, _] then ints["ret #{name}"] ? true : false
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
      if (n in [:sub, name, [:block, stmts, _], _]) && !name.include?("::")
        @no_infer[name] = true if @subs[name]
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
        @subs[name] = { params: params, returns: sub_returns(stmts) }
        return
      end
      n.each { |c| find_subs(c) }
    end

    # my $x = shift;
    def shift_param(st)
      # Only when the whole pattern matches: a failed match can leave name
      # bound by the part that did.
      return nil unless st in [:assign, "=", [:my, [[:var, name, :scalar, _]], _], [:call, "shift", [], _], _]
      name
    end

    # my ($x, $y) = @_;
    def list_params(st)
      return nil unless st in [:assign, "=", [:mylist, vars, _], [:var, "_args", *], _]
      vars.all? { |v| v in [:var, _, :scalar, _] } ? vars.map { |(_, name, _, _)| name } : nil
    end

    def uses_args?(n)
      return false unless n.is_a?(Array)
      case n
      in [:sub | :anon_sub, *] then false
      # Any node that names @_ itself: [:var, "_args", ...], [:elem, "_args", ...].
      in [_, "_args", *] then true
      in [:call, "shift" | "pop", [], _] then true
      else n.any? { |c| uses_args?(c) }
      end
    end

    # nil when some return is not a plain value (a bare return, or the last
    # statement is a loop or a condition).
    def sub_returns(stmts)
      values = []
      return nil unless collect_returns(stmts, values)
      last = stmts[-1]
      return nil if last.nil?
      unless last in [:return, *]
        return nil if Node::NOT_VALUES.include?(last[0])
        values << last
      end
      values
    end

    def collect_returns(n, values)
      return true unless n.is_a?(Array)
      case n
      in [:sub | :anon_sub, *] then return true
      in [:return, nil, _] then return false
      in [:return, value, _] then values << value
      else nil
      end
      n.all? { |c| collect_returns(c, values) }
    end

    def add(name, rhs)
      (@assigns[name] ||= []) << rhs
    end

    def poison_target(t)
      return unless t.is_a?(Array)
      if t in [:assign, _, target, _, _]
        t = target
      end
      case t
      in [:my | :our | :local | :state | :mylist, vars, _] then vars.each { |v| poison_target(v) }
      in [:var, name, *] then @poisoned[name] = true
      else nil
      end
    end

    def collect(n)
      return unless n.is_a?(Array)
      case n
      in [:sub, name, *]
        saved = [@cur_sub, @cur_sub_name]
        @cur_sub = @subs[name]
        @cur_sub_name = name
        n.each { |c| collect(c) }
        @cur_sub, @cur_sub_name = saved
        return
      in [:funcref, name, _] then @no_infer[name] = true
      in [:method, _, name, args, _]
        @no_infer[name] = true
        args.each { |a| poison_target(a) } if @alias_call && @alias_call.call(n)
      in [:assign, *]
        record_assign(n)
        return
      in [:my | :mylist, vars, _]
        unless @in_assign
          vars.each do |v|
            next unless v in [:var, name, :scalar, _]
            @poisoned[name] = true
          end
        end
      in [:our | :state | :local, vars, _] then vars.each { |v| poison_target(v) }
      in [:bind, _, target, _, _] then poison_target(target)
      in [:ref, target, _] then poison_target(target)
      in [:call, name, args, _]
        (@calls[name] ||= []) << args if @subs[name]
        if ["chomp", "chop", "open", "undef", "substr", "read"].include?(name) && args[0]
          poison_target(args[0])
        end
        args.each { |a| poison_target(a) } if @alias_call && @alias_call.call(n)
      in [:foreach, [:mylist, vars, _], *] then vars.each { |v| poison_target(v) }
      in [:foreach, loop_var, list, _, _]
        var = (loop_var in [:my, [only], _]) ? only : loop_var
        var => [_, var_name, *]
        if list in [:list, [[:range, from, to, _]], _]
          add(var_name, from)
          add(var_name, to)
        else
          @poisoned[var_name] = true
        end
      in [:try, _, var, *] then poison_target(var)
      else nil
      end
      n.each { |c| collect(c) }
    end

    def record_assign(n)
      n => [:assign, op, lhs, rhs, line]
      targets = (lhs in [:my | :mylist | :list | :our | :local | :state, listed, _]) ? listed : [lhs]
      single = !(lhs in [:mylist | :list, *]) && targets.size == 1
      params = @cur_sub ? @cur_sub[:params] : []
      if (lhs in [:mylist, *]) && (rhs in [:var, "_args", *]) && !params.empty? &&
         targets.map { |(_, name)| name } == params
        params.each_with_index { |v, k| add(v, [:param, @cur_sub_name, k]) }
        return
      end
      if single && (targets[0] in [:var, name, :scalar, _]) && !(lhs in [:local | :state, *])
        if op == "=" && (rhs in [:call, "shift", [], _]) && params.include?(name)
          add(name, [:param, @cur_sub_name, params.index(name)])
        elsif op == "="
          add(name, rhs)
        elsif ["+=", "-=", "*=", "%="].include?(op)
          add(name, [:binop, op[0...-1], targets[0], rhs, line])
        else
          @poisoned[name] = true
        end
      else
        targets.each { |t| poison_target(t) }
      end
      @in_assign = true
      collect(rhs)
      collect(lhs) unless lhs in [:my | :mylist, *]
      @in_assign = false
    end
  end
end

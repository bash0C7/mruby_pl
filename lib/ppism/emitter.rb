module Ppism
  # Perl tree -> Ruby source, in three passes:
  #   1. resolve: give every Perl variable its Ruby name (locals, globals for
  #      file-scope variables a sub uses, x_2 for an inner my that hides x)
  #   2. infer:   find the variables that only ever hold integers
  #   3. emit:    write Ruby, plain where integers are proven and through
  #               Ppism::Runtime where Perl's semantics differ from Ruby's
  #
  # Values: undef is nil, numbers and strings are Ruby's, @a is an Array,
  # %h a Hash with String keys, a reference a Runtime::Ref (or a Proc for
  # code), and $_ the global $ppism_topic.
  class Emitter
    R = "Ppism::Runtime"

    RUBY_RESERVED = ["BEGIN", "END", "alias", "and", "begin", "break", "case", "class", "def",
                     "defined?", "do", "else", "elsif", "end", "ensure", "false", "for", "if", "in",
                     "module", "next", "nil", "not", "or", "redo", "rescue", "retry", "return",
                     "self", "super", "then", "true", "undef", "unless", "until", "when", "while",
                     "yield", "__FILE__", "__LINE__", "__method__", "it"]
    # Sub names that would shadow methods the generated code or Ruby relies on.
    RUBY_TAKEN_METHODS = ["print", "puts", "p", "format", "sprintf", "printf", "loop", "raise",
                          "require", "load", "eval", "exit", "catch", "throw", "lambda", "proc",
                          "rand", "sleep", "gets", "open", "system", "send", "class", "freeze",
                          "hash", "inspect", "dup", "clone", "method", "tap", "then", "display",
                          "binding", "caller", "fork", "test", "select", "sub", "first", "sum",
                          "max", "min"]
    BUILTINS = ["print", "say", "printf", "sprintf", "join", "push", "unshift", "pop", "shift",
                "scalar", "reverse", "sort", "length", "lc", "uc", "lcfirst", "ucfirst", "int",
                "abs", "defined", "die", "warn", "undef", "map", "grep", "keys", "values", "each",
                "exists", "delete", "splice", "split", "substr", "index", "rindex", "chomp", "chop",
                "chr", "ord", "hex", "oct", "sqrt", "exp", "log", "sin", "cos", "atan2", "rand",
                "srand", "time", "exit", "ref", "bless", "wantarray", "open", "close", "eof",
                "readline", "eval", "quotemeta", "sprintf", "local", "lock", "fc", "uc", "binmode",
                "tie"]
    # builtin:: (5.36) functions, used when the program has no sub of that name.
    BUILTIN_MODULE = ["trim", "ceil", "floor", "blessed", "reftype", "refaddr", "indexed",
                      "true", "false", "is_bool", "weaken", "unweaken", "is_weak", "stringify",
                      "created_as_string", "created_as_number"]
    # List::Util and friends, used when the program has no sub of that name.
    LIST_UTIL = ["sum", "sum0", "max", "min", "first", "any", "all", "none", "reduce",
                 "shuffle", "uniq", "maxstr", "minstr", "product"]
    NUM_CMP = { "==" => "==", "!=" => "!=", "<" => "<", ">" => ">", "<=" => "<=", ">=" => ">=" }
    NUM_CMP_FN = { "==" => "num_eq", "!=" => "num_ne", "<" => "num_lt", ">" => "num_gt",
                   "<=" => "num_le", ">=" => "num_ge" }
    STR_CMP_FN = { "eq" => "str_eq", "ne" => "str_ne", "lt" => "str_lt", "gt" => "str_gt",
                   "le" => "str_le", "ge" => "str_ge" }
    ARITH_FN = { "+" => "add", "-" => "sub", "*" => "mul", "/" => "div", "%" => "mod", "**" => "pow",
                 "x" => "repeat", "." => "concat", "|" => "bor", "&" => "band", "^" => "bxor",
                 "<<" => "shl", ">>" => "shr",
                 "i+" => "iadd", "i-" => "isub", "i*" => "imul", "i/" => "idiv", "i%" => "imod" }
    RELATIONAL = ["<", ">", "<=", ">=", "lt", "gt", "le", "ge"]
    EQUALITY = ["==", "!=", "eq", "ne"]

    def initialize(tree)
      @tree = tree
    end

    def emit
      unqualify_list_util(@tree)
      resolver = Resolver.new(@tree)
      resolved = resolver.resolve
      @user_subs = resolver.user_subs
      @alias_subs = {}
      @alias_methods = {}
      collect_alias_subs(resolved)
      @ints = IntInference.new(resolved, resolver.undeclared, lambda { |e| alias_call?(e) }).int_vars
      @list_subs = {}
      collect_list_subs(resolved)
      # Only a program that asks wantarray pays for passing the context.
      @want = uses_wantarray?(resolved)
      # Without strict, Perl makes a variable on first use. Each run starts
      # them afresh: Ruby globals would otherwise carry over between runs.
      @preamble = resolver.undeclared.keys.map { |k| "#{k} = #{empty_value(k)}" }.join("; ")
      @out = ""
      @line = 1
      @temp = 0
      @loops = []
      @in_sub = false
      @label = nil
      subs = resolved[1].select { |s| s[0] == :sub }
      rest = resolved[1].reject { |s| s[0] == :sub }
      # Perl defines every sub, and runs every use parent, before the program
      # runs; Ruby defines a method when execution reaches `def`, so they go
      # first, the ones inside package blocks too. The blocks' other
      # statements stay where they are.
      rest = rest.map { |s| take_compile_time(s, subs) }
      subs.each { |s| emit_stmt(s, 0) }
      emit_stmts(rest, 0)
      # On the first line, so the Ruby lines still match the Perl lines.
      @out = "#{@preamble}; " + @out unless @preamble.empty?
      @out += "\n" unless @out.end_with?("\n")
      @out
    end

    private

    def take_compile_time(s, into)
      return s unless s[0] == :package_block
      kept = s[2][1].reject do |t|
        early = t[0] == :sub || t[0] == :use_isa
        into << t if early
        early
      end
      [s[0], s[1], [s[2][0], kept.map { |t| take_compile_time(t, into) }, *s[2][2..-1]], *s[3..-1]]
    end

    def empty_value(name)
      return "[]" if name.end_with?("_ary")
      return "{}" if name.end_with?("_h")
      "nil"
    end

    def uses_wantarray?(n)
      return false unless n.is_a?(Array)
      return true if n[0] == :call && n[1] == "wantarray"
      n.any? { |c| uses_wantarray?(c) }
    end

    # Subs that write to an element of @_, so their caller's variables must
    # see the change. A sub that also shifts or splices @_ is left out: the
    # indexes would no longer match the caller's arguments.
    def collect_alias_subs(n)
      return unless n.is_a?(Array)
      if n[0] == :sub && writes_args?(n[2]) && !moves_args?(n[2])
        @alias_subs[n[1]] = true
        @alias_methods[n[1].split("::")[-1]] = true
      end
      n.each { |c| collect_alias_subs(c) }
    end

    def args_elem?(e)
      e.is_a?(Array) && e[0] == :elem && e[1] == "_args"
    end

    def args_array?(e)
      e.is_a?(Array) && e[0] == :var && e[1] == "_args" && e[2] == :array
    end

    def writes_args?(n)
      return false unless n.is_a?(Array)
      return false if n[0] == :sub || n[0] == :anon_sub
      case n[0]
      when :assign then return true if args_elem?(n[2])
      when :postfix, :unop then return true if (n[1] == "++" || n[1] == "--") && args_elem?(n[2])
      when :bind then return true if args_elem?(n[2]) && (n[3][0] == :subst || n[3][0] == :trans)
      when :foreach then return true if args_array?(n[2])
      when :call then return true if ["chomp", "chop"].include?(n[1]) && args_elem?(n[2][0])
      end
      n.any? { |c| writes_args?(c) }
    end

    def moves_args?(n)
      return false unless n.is_a?(Array)
      return false if n[0] == :sub || n[0] == :anon_sub
      if n[0] == :call && ["shift", "pop", "unshift", "splice"].include?(n[1])
        return true if n[2].empty? || args_array?(n[2][0])
      end
      return true if n[0] == :assign && args_array?(n[2])
      n.any? { |c| moves_args?(c) }
    end

    # A call whose callee writes to @_.
    def alias_call?(e)
      case e[0]
      when :call
        target = @user_subs[e[1]]
        return false if BUILTINS.include?(e[1]) && !target.is_a?(String)
        @alias_subs[target.is_a?(String) ? target : e[1]] ? true : false
      when :method then @alias_methods[e[2]] ? true : false
      else false
      end
    end

    # Runs the call, then copies what the callee left in @_ back into the
    # variables passed. Only the arguments up to the first one whose element
    # count is unknown here (a list call, a hash) are copied.
    def aliased(e, code)
      args = e[0] == :method ? e[3] : e[2]
      offset = e[0] == :method ? "1" : "0"
      backs = []
      args.each do |a|
        if a[0] == :var && a[2] == :scalar
          backs << [a, offset]
          offset = "#{offset} + 1"
        elsif a[0] == :var && a[2] == :array
          backs << [a, offset]
          offset = "#{offset} + #{a[1]}.size"
        elsif SINGLE_VALUES.include?(a[0])
          offset = "#{offset} + 1"
        else
          break
        end
      end
      return code if backs.empty?
      r = temp
      t = temp
      writes = backs.map do |v, off|
        if v[2] == :array
          "#{v[1]}.replace(#{t}[#{off}, #{v[1]}.size])"
        else
          assign_to(v, "#{t}[#{off}]")
        end
      end
      "(#{r} = #{code}; #{t} = #{R}.last_args; #{writes.join("; ")}; #{r})"
    end

    SINGLE_VALUES = [:num, :str, :interp, :elem, :helem, :index, :hindex, :binop, :ref,
                     :anon_array, :anon_hash, :anon_sub]

    def collect_list_subs(n)
      return unless n.is_a?(Array)
      if n[0] == :sub && (returns_list?(n[2]) || implicit_list?(n[2]))
        @list_subs[n[1]] = true
      end
      n.each { |c| collect_list_subs(c) }
    end

    # ---- output helpers --------------------------------------------------

    def put_line(depth, code, src_line = nil)
      if src_line
        while @line < src_line
          @out += "\n"
          @line += 1
        end
      end
      @out += ("  " * depth) + code + "\n"
      @line += 1 + count_newlines(code)
    end

    def count_newlines(s)
      n = 0
      s.each_char { |c| n += 1 if c == "\n" }
      n
    end

    def temp
      @temp += 1
      "_t#{@temp}"
    end

    # The Ruby lines for a block, to be embedded in an expression.
    def capture(depth)
      saved_out = @out
      saved_line = @line
      @out = ""
      yield
      code = @out
      @out = saved_out
      @line = saved_line
      code.chomp
    end

    def block_body(block, depth)
      capture(depth) { emit_block(block, depth) }
    end

    # ---- statements ------------------------------------------------------

    def emit_block(block, depth)
      block => [:block, stmts, _]
      emit_stmts(stmts, depth)
    end

    # `local` lasts to the end of the enclosing block, so the statements
    # after it go inside the begin/ensure that puts the old value back.
    def emit_stmts(stmts, d)
      stmts.each_with_index do |s, i|
        target = local_target(s)
        if target
          emit_local(s, target, stmts[(i + 1)..-1], d)
          return
        end
        if s in [:defer, deferred, line]
          # The rest of the block runs first; the deferred block on the way out.
          put_line(d, "begin", line)
          emit_stmts(stmts[(i + 1)..-1], d + 1)
          put_line(d, "ensure")
          emit_block(deferred, d + 1)
          put_line(d, "end")
          return
        end
        emit_stmt(s, d)
      end
    end

    NOT_VALUES = [:if, :while, :cfor, :foreach, :label, :bare_block, :do_while, :return, :last,
                  :next, :redo, :package, :package_block, :yada, :try, :sub, :defer, :class,
                  :use_parent, :our, :state, :my, :mylist, :local]

    # A sub returns its last statement's value; in list context it is a list.
    # [:implicit_return, stmt, line] is the Emitter's own node for it.
    def with_implicit_return(block)
      block => [:block, stmts, line]
      last = stmts[-1]
      return block if last.nil? || NOT_VALUES.include?(last.first) || local_target(last)
      [:block, stmts[0...-1] + [[:implicit_return, last, Node.line(last)]], line]
    end

    def local_target(s)
      case s
      in [:local, targets, _] then targets
      in [:assign, _, [:local, targets, _], _, _] then targets
      else nil
      end
    end

    def emit_local(s, targets, rest, d)
      saves = targets.map { |t| [t, temp] }
      saves.each { |t, v| put_line(d, "#{v} = #{expr(t)}", Node.line(s)) }
      put_line(d, "begin")
      if s in [:assign, op, _, value, _]
        put_line(d + 1, targets.size == 1 ? assign_op(op, targets[0], value) : list_assign(targets, value))
      else
        targets.each { |t| put_line(d + 1, assign_to(t, empty_value_of(t))) }
      end
      emit_stmts(rest, d + 1)
      put_line(d, "ensure")
      saves.each { |t, v| put_line(d + 1, assign_to(t, v)) }
      put_line(d, "end")
    end

    def emit_stmt(s, d)
      l = Node.line(s)
      case s
      in [:sub, name, block, _]
        package_sub = name.include?("::")
        put_line(d, package_sub ? "#{R}.defsub(#{name.inspect}, lambda do |*_args|" : "def #{name}(*_args)", l)
        was = @in_sub
        loops = @loops
        @in_sub = true
        @loops = []
        if @alias_subs[name]
          put_line(d + 1, "begin")
          emit_block(with_implicit_return(block), d + 2)
          put_line(d + 1, "ensure")
          put_line(d + 2, "#{R}.last_args = _args")
          put_line(d + 1, "end")
        else
          emit_block(with_implicit_return(block), d + 1)
        end
        @in_sub = was
        @loops = loops
        put_line(d, package_sub ? "end)" : "end")
      in [:implicit_return, value, _] then put_line(d, return_value(value), l)
      in [:class, *] then emit_class(s, d, l)
      in [:if, branches, else_block, _]
        branches.each_with_index do |(test, body), i|
          put_line(d, "#{i == 0 ? "if" : "elsif"} #{cond(test)}", i == 0 ? l : nil)
          emit_block(body, d + 1)
        end
        if else_block
          put_line(d, "else")
          emit_block(else_block, d + 1)
        end
        put_line(d, "end")
      in [:while, test, block, _]
        c = (test in [:readline, *]) ? "!($ppism_topic = #{readline(test)}).nil?" : cond(test)
        loop_body(d, "while #{c}", l, block, [:plain])
      in [:cfor, init, test, step_expr, block, _]
        put_line(d, stmt_expr(init), l) if init
        step = step_expr ? stmt_expr(step_expr) : nil
        loop_body(d, "while #{test ? cond(test) : "true"}", init ? nil : l, block, step ? [:step, step] : [:plain], step)
      in [:foreach, *] then emit_foreach(s, d, l)
      in [:label, label, stmt, _]
        @label = label
        emit_stmt(stmt, d)
        @label = nil
      in [:bare_block, block, _] then loop_body(d, "1.times do", l, block, [:plain])
      in [:do_while, block, test, _]
        put_line(d, "begin", l)
        @loops.push([:plain])
        emit_block(block, d + 1)
        @loops.pop
        put_line(d, "end while #{cond(test)}")
      # EXPR or return / EXPR and last: a Ruby modifier, since a jump
      # cannot be a value inside an expression.
      in [:or | :and => kind, left, [:return | :last | :next | :redo, *] => jump, _]
        code = (jump in [:return, value, _]) ? "return #{return_value(value)}" : loop_control(jump)
        put_line(d, "#{code} #{kind == :or ? "unless" : "if"} #{cond(left)}", l)
      in [:return, value, _] then put_line(d, "return #{return_value(value)}", l)
      in [:last | :next | :redo, *] then put_line(d, loop_control(s), l)
      in [:package | :package_name, *] then nil
      in [:package_block, _, block, _] then emit_block(block, d)
      in [:yada, _] then put_line(d, "raise #{R}::Die.new(\"Unimplemented at - line #{l}.\\n\")", l)
      in [:try, block, [:var, var_name, *], handler, *finally, _]
        put_line(d, "begin", l)
        emit_block(block, d + 1)
        put_line(d, "rescue #{R}::Die, StandardError => _e")
        put_line(d + 1, "#{var_name} = #{R}.die_value(_e)")
        emit_block(handler, d + 1)
        unless finally.empty?
          put_line(d, "ensure")
          emit_block(finally[0], d + 1)
        end
        put_line(d, "end")
      else
        put_line(d, stmt_expr(s), l)
      end
    end

    # class NAME { field ...; method ...; ADJUST ... } (5.38): a constructor
    # NAME::new and one sub per method. Inside them the fields are Ruby
    # locals, loaded from the object at the start and stored back at the end.
    # Each field is [ruby_local, name, kind, attrs, default] (Resolver).
    def emit_class(s, d, l)
      s => [:class, name, fields, members, _]
      put_line(d, "#{R}.defsub(#{(name + "::new").inspect}, lambda do |*_args|", l)
      put_line(d + 1, "_self = #{R}.bless(#{R}::Ref.new({}), _args.shift)")
      put_line(d + 1, "_params = #{R}.hash_from(_args)")
      fields.each do |local, key, kind, attrs, default|
        init = default ? (kind == :scalar ? expr(default) : list(default)) : (kind == :array ? "[]" : (kind == :hash ? "{}" : "nil"))
        init = "#{R}.hash_from(#{init})" if kind == :hash && default
        if attrs.include?("param")
          put_line(d + 1, "#{local} = _params.key?(#{key.inspect}) ? _params[#{key.inspect}] : #{init}")
        else
          put_line(d + 1, "#{local} = #{init}")
        end
      end
      members.each do |m|
        next unless m in [:adjust, block, _]
        emit_block(block, d + 1)
      end
      fields.each { |local, key, *| put_line(d + 1, "_self.target[#{key.inspect}] = #{local}") }
      put_line(d + 1, "_self")
      put_line(d, "end)")
      fields.each do |_, key, _, attrs, _|
        next unless attrs.include?("reader")
        put_line(d, "#{R}.defsub(#{(name + "::" + key).inspect}, lambda { |*_args| _args[0].target[#{key.inspect}] })")
      end
      members.each do |m|
        next unless m in [:method_def, method_name, block, line]
        put_line(d, "#{R}.defsub(#{(name + "::" + method_name).inspect}, lambda do |*_args|", line)
        put_line(d + 1, "_self = _args.shift")
        fields.each { |local, key, *| put_line(d + 1, "#{local} = _self.target[#{key.inspect}]") }
        put_line(d + 1, "begin")
        was = @in_sub
        @in_sub = true
        emit_block(with_implicit_return(block), d + 2)
        @in_sub = was
        put_line(d + 1, "ensure")
        fields.each { |local, key, *| put_line(d + 2, "_self.target[#{key.inspect}] = #{local}") }
        put_line(d + 1, "end")
        put_line(d, "end)")
      end
      emit_stmts(members.reject { |m| m in [:method_def | :adjust, *] }, d)
    end

    # A loop whose body may be the target of `next LABEL` / `last LABEL`:
    # Ruby has no labelled loops, so a labelled body is wrapped in
    # catch(:LABEL_next) inside catch(:LABEL_last).
    def loop_body(d, header, l, block, kind, step = nil, tail = nil)
      label = @label
      @label = nil
      if label
        put_line(d, "catch(:#{label}_last) do", l)
        d += 1
        l = nil
      end
      put_line(d, header, l)
      if label
        put_line(d + 1, "catch(:#{label}_next) do")
        @loops.push([:labelled, label])
        emit_block(block, d + 2)
        @loops.pop
        put_line(d + 1, "end")
        put_line(d + 1, tail) if tail
        put_line(d + 1, step) if step
      else
        @loops.push(kind)
        emit_block(block, d + 1)
        @loops.pop
        put_line(d + 1, tail) if tail
        put_line(d + 1, step) if step
      end
      put_line(d, "end")
      if label
        put_line(d - 1, "end")
      end
    end

    # A jump: [:last | :next | :redo, line], or with a label before the line.
    # @loops holds the Emitter's own marks: [:plain], [:labelled, label],
    # [:step, code], [:alias, var].
    def loop_control(s)
      loop = @loops[-1] || [:plain]
      case s
      in [:redo, label, _]
        # Restarting an outer loop's body from inside an inner one has no
        # Ruby jump to land on.
        return "redo" if loop == [:labelled, label]
        raise ParseError.new("redo #{label} from an inner loop is not supported", Node.line(s))
      in [kind, label, _] then "throw :#{label}_#{kind == :last ? "last" : "next"}"
      # Ruby's redo restarts the body of a while or a block just as Perl's
      # does, skipping the condition and the step.
      in [:redo, _] then "redo"
      in [kind, _]
        case loop
        in [:labelled, label] then kind == :last ? "throw :#{label}_last" : "next"
        in _ if kind == :last then "break"
        in [:step, step] then "#{step}; next"
        in [:alias, var] then "next #{var}"
        else "next"
        end
      end
    end

    def emit_foreach(s, d, l)
      s => [:foreach, loop_var, items, block, _]
      if loop_var in [:mylist, vars, _]
        names = vars.map { |(_, name)| name }
        loop_body(d, "#{list(items)}.each_slice(#{names.size}) do |#{names.join(", ")}|", l, block, [:plain])
        return
      end
      var = (loop_var in [:my, [only], _]) ? only : loop_var
      var => [:var, var_name, *]
      if var_name == "$ppism_topic"
        # A global loop variable ($_): set it per element, write it back so
        # the element is aliased, and restore it afterwards (Perl localizes).
        loop_body(d, "#{R}.each_topic(#{foreach_source(items)}) do", l, block, [:plain])
      elsif var_name.start_with?("$")
        loop_body(d, "#{R}.each_global(#{foreach_source(items)}, lambda { #{var_name} }, lambda { |v| #{var_name} = v }) do", l, block, [:plain])
      elsif (items in [:var, array_name, :array, _]) && writes_var?(block, var_name)
        # Perl aliases the loop variable to each element; map! writes the
        # value back, so the body ends with the variable and next passes it.
        loop_body(d, "#{array_name}.map! do |#{var_name}|", l, block, [:alias, var_name], nil, var_name)
      else
        loop_body(d, "#{list(items)}.each do |#{var_name}|", l, block, [:plain])
      end
    end

    # The array itself when there is one, so element writes go back to it.
    def foreach_source(e)
      case e
      in [:var, name, :array, _] then name
      in [:deref, "@", ref, _] then "#{R}.aref(#{expr(ref)})"
      else list(e)
      end
    end

    # An expression used as a statement: its value is dropped, which lets
    # ++ and compound assignment take their simplest Ruby form.
    def stmt_expr(e)
      case e
      in [:postfix | :unop, "++" | "--" => op, target, _] then incdec_stmt(op, target)
      in [:my | :mylist, vars, _] then vars.map { |v| "#{v[1]} = #{empty_value_of(v)}" }.join("; ")
      in [:our, *] then "nil"
      in [:state, vars, _]
        inits = vars.filter_map { |v| "#{v[1]} ||= #{empty_value_of(v)}" unless v in [:var, _, :scalar, _] }
        inits.empty? ? "nil" : inits.join("; ")
      in [:assign, _, target, value, _]
        return assign(e) unless list_lhs?(target)
        target => [_, targets, _]
        list_assign(targets, value)
      else expr(e)
      end
    end

    def empty_value_of(v)
      case v
      in [:var, _, :array, _] then "[]"
      in [:var, _, :hash, _] then "{}"
      else "nil"
      end
    end

    def incdec_stmt(op, target)
      sign = op == "++" ? "+" : "-"
      if (target in [:var, name, *]) && int?(target)
        "#{name} #{sign}= 1"
      elsif op == "++"
        assign_to(target, "#{R}.incr(#{expr(target)})")
      else
        assign_to(target, "#{R}.sub(#{expr(target)}, 1)")
      end
    end

    # return (a, b) gives a ListValue and return @x a copy of the Array, so a
    # call in scalar context can tell "last element" from "count".
    def return_value(e)
      case e
      in nil then "#{R}.list_ret"
      in [:list, items, _] then "#{R}.list_ret(#{args(items)})"
      in [:cond, test, then_value, else_value, _] then "(#{cond(test)} ? #{return_value(then_value)} : #{return_value(else_value)})"
      in [:var, name, :array, _] then "#{name}.dup"
      in [:var, name, :hash, _] then "#{R}.hash_list(#{name})"
      else
        return "#{R}.list_of(#{call(e)})" if user_list_call?(e)
        case e
        # The callee's value as it is, as `return f()` does: the caller's
        # context decides. list() would make an Array, whose size is what a
        # scalar caller then got (return $self->NEXTKEY gave 1).
        in [:method, *] then method_call(e)
        in [:call_ref, code, call_args, _] then "#{R}.call_code(#{expr(code)}#{call_args.empty? ? "" : ", " + args(call_args)})"
        else listy?(e) ? list(e) : expr(e)
        end
      end
    end

    def returns_list?(n)
      return false unless n.is_a?(Array)
      case n
      in [:anon_sub, *] then false
      in [:return, v, _] then v.nil? || (v in [:list, *]) || (v in [:var, _, :array | :hash, _]) || listy?(v)
      else n.any? { |c| returns_list?(c) }
      end
    end

    def implicit_list?(block)
      block => [:block, stmts, _]
      last = stmts[-1]
      last && !NOT_VALUES.include?(last.first) && listy?(last)
    end

    def user_sub_call?(e)
      (e in [:call, name, *]) && @user_subs[name]
    end

    def user_list_call?(e)
      return false unless user_sub_call?(e)
      e => [:call, name, *]
      @list_subs[name] || @list_subs[Resolver.sub_name(name)]
    end

    def writes_var?(n, name)
      return false unless n.is_a?(Array)
      case n
      in [:assign, _, [:var, target, *], *] if target == name then true
      in [:postfix | :unop, "++" | "--", [:var, target, *], _] if target == name then true
      in [:bind, _, [:var, target, *], *] if target == name then true
      else n.any? { |c| writes_var?(c, name) }
      end
    end

    # ---- conditions (Ruby booleans) ------------------------------------

    def cond(e)
      case e
      in [:not, inner, _] then return "!(#{cond(inner)})"
      in [:and, left, right, _] then return "(#{cond(left)} && #{cond(right)})"
      in [:or, left, right, _] then return "(#{cond(left)} || #{cond(right)})"
      in [:binop, *]
        c = comparison(e)
        return c if c
      in [:var, name, :array | :hash, _] then return "!#{name}.empty?"
      in [:num, value, _] then return value == 0 ? "false" : "true"
      in [:bind, *] then return bind_cond(e)
      in [:match, *] then return "#{R}.match?($ppism_topic, #{regex(e)})"
      in [:assign, _, target, _, _] then return "(#{expr(e)} > 0)" if list_lhs?(target)
      else nil
      end
      return "(#{expr(e)} != 0)" if int?(e)
      "#{R}.truthy?(#{expr(e)})"
    end

    # The Emitter's own nodes for a chained comparison: [:temp, name, line]
    # reads a temporary, [:assign_temp, name, value, line] sets it.
    def comparison(e)
      e => [:binop, op, left, right, line]
      if (RELATIONAL.include?(op) || EQUALITY.include?(op)) &&
         (left in [:binop, inner_op, inner_left, inner_right, inner_line]) && same_tier?(op, inner_op)
        # 5.32 chained comparison: a < b < c is a < b && b < c, b once.
        t = temp
        first = comparison([:binop, inner_op, inner_left, [:assign_temp, t, inner_right, inner_line], inner_line])
        second = comparison([:binop, op, [:temp, t, line], right, line])
        return "(#{first} && #{second})"
      end
      if NUM_CMP[op]
        return "#{scalar(left)} #{op} #{scalar(right)}" if int?(left) && int?(right)
        return "#{R}.#{NUM_CMP_FN[op]}(#{scalar(left)}, #{scalar(right)})"
      end
      return "#{R}.#{STR_CMP_FN[op]}(#{expr(left)}, #{expr(right)})" if STR_CMP_FN[op]
      return "#{R}.isa?(#{expr(left)}, #{expr(right)})" if op == "isa"
      nil
    end

    def same_tier?(a, b)
      (RELATIONAL.include?(a) && RELATIONAL.include?(b)) || (EQUALITY.include?(a) && EQUALITY.include?(b))
    end

    # ---- expressions (Perl values) -------------------------------------

    # Besides the tree's kinds, the Emitter's own: [:temp, name, line],
    # [:assign_temp, name, value, line], [:temp_value, name, line] (a value
    # already held in a Ruby variable).
    def expr(e)
      case e
      in [:num, value, _] then num_literal(value)
      in [:str, value, _] then ruby_string(value)
      in [:interp, parts, _] then interp(parts)
      in [:var, name, :array | :hash, _] then "#{name}.size"
      in [:var, name, _, _] then name
      in [:special, *] then special(e)
      in [:temp, name, _] then name
      in [:assign_temp, name, value, _] then "(#{name} = #{expr(value)})"
      in [:elem, name, index, _] then int?(index) ? "#{name}[#{expr(index)}]" : "#{R}.elem(#{name}, #{expr(index)})"
      in [:helem, name, k, _] then "#{R}.hget(#{name}, #{key(k)})"
      in [:index, ref, index, _] then "#{R}.elem(#{R}.aref(#{expr(ref)}), #{expr(index)})"
      in [:hindex, ref, k, _] then "#{R}.hget(#{R}.href(#{expr(ref)}), #{key(k)})"
      in [:slice | :hslice | :lslice | :aslice_ref | :hslice_ref | :kvslice | :kvslice_index, *] then "#{list(e)}.last"
      in [:arylen, name, _] then "(#{name}.size - 1)"
      in [:my | :mylist, [[:var, name, *] => v, *], _] then "#{name} = #{empty_value_of(v)}"
      in [:our | :state, [[:var, name, *], *], _] then name
      in [:local, [first, *], _] then expr(first)
      in [:assign, op, target, value, _]
        # @a = LIST in scalar context is the number of elements on the right.
        lhs = (target in [:my | :our | :local | :state, [only], _]) ? only : target
        if op == "=" && (lhs in [:var, _, :array | :hash, _]) && !list_lhs?(target)
          t = temp
          return "(#{t} = #{list_copy(value)}; #{assign_op("=", lhs, [:temp_value, t, Node.line(e)])}; #{t}.size)"
        end
        assign(e)
      in [:temp_value, name, _] then name
      in [:binop, *] then binop(e)
      in [:unop, *] then unop(e)
      in [:postfix, *] then postfix(e)
      in [:not, *] then "#{R}.bool_val(#{cond(e)})"
      in [:and, left, right, _]
        t = temp
        "(#{R}.truthy?(#{t} = #{expr(left)}) ? #{expr(right)} : #{t})"
      in [:or, left, right, _]
        t = temp
        "(#{R}.truthy?(#{t} = #{expr(left)}) ? #{t} : #{expr(right)})"
      in [:or_d, left, right, _]
        t = temp
        "((#{t} = #{expr(left)}).nil? ? #{expr(right)} : #{t})"
      in [:cond, test, then_value, else_value, _] then "(#{cond(test)} ? #{expr(then_value)} : #{expr(else_value)})"
      in [:list, items, _] then items.empty? ? "nil" : expr(items[-1])
      in [:range, *] then list(e)
      in [:call, *] then user_list_call?(e) ? "#{R}.scalar_of(#{call(e)})" : call(e)
      in [:method, *] then "#{R}.scalar_of(#{method_call(e)})"
      in [:call_ref, code, call_args, _] then "#{R}.scalar_of(#{R}.call_code(#{expr(code)}#{call_args.empty? ? "" : ", " + args(call_args)}))"
      in [:ref, target, _] then make_ref(target)
      in [:funcref, name, _] then code_ref(name)
      in [:anon_array, items, line] then "#{R}::Ref.new(#{list([:list, items, line])})"
      in [:anon_hash, items, line] then "#{R}::Ref.new(#{R}.hash_from(#{list([:list, items, line])}))"
      in [:anon_sub, *] then anon_sub(e)
      in [:deref, *] then deref(e)
      in [:do_block, block, _] then "begin\n#{block_body(block, 1)}\nend"
      in [:eval_block, block, _] then "#{R}.eval_block {\n#{block_body(block, 1)}\n}"
      in [:bind, *] then bind(e)
      in [:match, *] then "#{R}.bool_val(#{R}.match?($ppism_topic, #{regex(e)}))"
      in [:subst | :trans, *]
        line = Node.line(e)
        bind([:bind, "=~", [:var, "$ppism_topic", :scalar, line], e, line])
      in [:qr, pat, flags, _] then "#{R}.qr(#{pattern(pat)}, #{flags.inspect})"
      in [:readline, *] then readline(e)
      in [:package_name, package, _] then ruby_string(package || "main")
      in [:isa_assign | :use_isa, package, parents, _] then "#{R}.set_isa(#{package.inspect}, #{list(parents)})"
      in [:fh, *] then fh(e)
      else
        raise ParseError.new("cannot translate #{e[0]}", Node.line(e))
      end
    end

    def num_literal(v)
      return "Ppism::Runtime::Uv.new(#{v.q}, #{v.r})" if v.is_a?(Runtime::Uv)
      return v.to_s unless v.is_a?(Float)
      return "(1.0 / 0)" if v.infinite?
      s = v.to_s
      s.include?(".") || s.include?("e") ? s : "#{s}.0"
    end

    # The value in a numeric context: an array counts its elements.
    def scalar(e)
      expr(e)
    end

    def special(e)
      case e
      in [:special, "cap", group, _] then "#{R}.cap(#{group})"
      in [:special, "prematch", _] then "#{R}.prematch"
      in [:special, "postmatch", _] then "#{R}.postmatch"
      in [:special, "named", *] then "#{R}.named_caps"
      in [:special, what, *, line] then raise ParseError.new("cannot translate special #{what}", line)
      end
    end

    def binop(e)
      e => [:binop, op, a, b, _]
      c = comparison(e)
      return "#{R}.bool_val(#{c})" if c
      if int?(e)
        return "#{paren(a)} #{op} #{paren(b)}"
      end
      case op
      when "x"
        return "#{R}.list_repeat(#{list(a)}, #{expr(b)}).last" if a in [:list, *]
        "#{R}.repeat(#{expr(a)}, #{expr(b)})"
      when "<=>" then "#{R}.num_cmp(#{expr(a)}, #{expr(b)})"
      when "cmp" then "#{R}.str_cmp(#{expr(a)}, #{expr(b)})"
      when "xor", "^^" then "#{R}.bool_val(#{cond(a)} ^ #{cond(b)})"
      else "#{R}.#{ARITH_FN[op]}(#{expr(a)}, #{expr(b)})"
      end
    end

    def paren(e)
      s = expr(e)
      (e in [:binop | :unop, *]) ? "(#{s})" : s
    end

    def unop(e)
      e => [:unop, op, operand, _]
      case op
      when "-"
        return "-#{paren(operand)}" if int?(operand)
        "#{R}.neg(#{expr(operand)})"
      when "~" then "#{R}.bnot(#{expr(operand)})"
      when "++", "--"
        sign = op == "++" ? "+" : "-"
        if (operand in [:var, name, *]) && int?(operand)
          return "(#{name} #{sign}= 1)"
        end
        "(#{incdec_stmt(op, operand)})"
      else expr(operand)
      end
    end

    def postfix(e)
      e => [:postfix, op, target, _]
      t = temp
      "(#{t} = #{expr(target)}; #{incdec_stmt(op, target)}; #{t})"
    end

    def list_lhs?(lhs)
      case lhs
      in [:mylist | :list, *] then true
      in [:local | :our | :state, vars, _] then vars.size > 1
      else false
      end
    end

    # [:temp_list, name, line] is the Emitter's own: a list already held in
    # a Ruby variable.
    def assign(e)
      e => [:assign, op, lhs, rhs, line]
      if list_lhs?(lhs)
        # In an expression a list assignment counts the right-hand side.
        t = temp
        lhs => [_, targets, _]
        return "(#{t} = #{list(rhs)}; #{list_assign(targets, [:temp_list, t, line])}; #{t}.size)"
      end
      if lhs in [:state, [[:var, name, *] => v, *], _]
        return "(#{name}_init ? #{name} : (#{name}_init = true; #{assign_op(op, v, rhs)}))"
      end
      if lhs in [:my | :our | :local, [first, *], _]
        lhs = first
      end
      assign_op(op, lhs, rhs)
    end

    # An array or hash among the targets takes the rest, like Ruby's splat.
    def list_assign(targets, rhs)
      src = (rhs in [:temp_list, held, *]) ? held : list(rhs)
      return src if targets.empty?
      simple = targets.all? { |v| v in [:var, *] } &&
               targets.count { |v| !(v in [:var, _, :scalar, _]) } <= 1 &&
               (targets.all? { |v| v in [:var, _, :scalar, _] } || (targets[-1] in [:var, _, :array, _]))
      if simple
        names = targets.map { |(_, name, kind, _)| kind == :array ? "*#{name}" : name }
        return "#{names[0]}, = #{src}" if names.size == 1 && !names[0].start_with?("*")
        return "#{names.join(", ")} = #{src}"
      end
      t = temp
      parts = ["#{t} = #{src}.dup"]
      targets.each do |v|
        case v
        in [:var, name, :array, _] then parts << "#{name} = #{t}.slice!(0, #{t}.size)"
        in [:var, name, :hash, _] then parts << "#{name} = #{R}.hash_from(#{t}.slice!(0, #{t}.size))"
        in [:call, "undef", *] then parts << "#{t}.shift"
        else parts << assign_to(v, "#{t}.shift")
        end
      end
      parts.join("; ")
    end

    def assign_op(op, lhs, rhs)
      case lhs
      in [:var, name, :array, _]
        return "#{name} = #{list_copy(rhs)}" if op == "="
        return "#{name} = #{R}.list_repeat(#{name}, #{expr(rhs)})" if op == "x="
      in [:var, name, :hash, _] if op == "=" then return "#{name} = #{R}.hash_from(#{list(rhs)})"
      in [:slice | :hslice, *] if op == "=" then return slice_assign(lhs, rhs)
      in [:deref, *] if op == "=" then return deref_assign(lhs, rhs)
      else nil
      end
      if op == "="
        return assign_to(lhs, scalar_value(rhs))
      end
      base = op[0...-1]
      if (lhs in [:var, name, *]) && int?([:binop, base, lhs, rhs, Node.line(lhs)])
        return "#{name} #{op} #{expr(rhs)}"
      end
      current = expr(lhs)
      value = case base
              when "||" then "(#{R}.truthy?(#{current}) ? #{current} : #{expr(rhs)})"
              when "&&" then "(#{R}.truthy?(#{current}) ? #{expr(rhs)} : #{current})"
              when "//" then "(#{current}.nil? ? #{expr(rhs)} : #{current})"
              else "#{R}.#{ARITH_FN[base]}(#{current}, #{expr(rhs)})"
              end
      assign_to(lhs, value)
    end

    # A scalar assignment takes the right side in scalar context.
    def scalar_value(rhs)
      case rhs
      in [:var, name, :array | :hash, _] then "#{name}.size"
      in [:call, "grep" | "map" | "keys" | "values", *] then "#{list(rhs)}.size"
      else expr(rhs)
      end
    end

    def assign_to(lhs, value)
      case lhs
      in [:var, name, :array, _] then "#{name} = #{R}.list_of(#{value})"
      in [:var, name, :hash, _] then "#{name} = #{R}.hash_from(#{R}.list_of(#{value}))"
      in [:var, name, _, _] then "#{name} = #{value}"
      in [:elem, name, index, _] then "#{R}.set_elem(#{name}, #{expr(index)}, #{value})"
      in [:helem, name, k, _] then "#{R}.hset(#{name}, #{key(k)}, #{value})"
      in [:index, ref, index, _] then "#{R}.set_elem(#{viv(ref, :array)}, #{expr(index)}, #{value})"
      in [:hindex, ref, k, _] then "#{R}.hset(#{viv(ref, :hash)}, #{key(k)}, #{value})"
      in [:my | :our | :local | :state, [first, *], _] then assign_to(first, value)
      in [:deref, "$", ref, _] then "#{R}.sref(#{expr(ref)}).set(#{value})"
      in [:deref, sigil, _, line] then raise ParseError.new("cannot assign to #{sigil}{}", line)
      in [:call, "substr", [target, offset, *rest], _]
        len = rest[0] ? expr(rest[0]) : "nil"
        assign_to(target, "#{R}.substr_replace(#{expr(target)}, #{expr(offset)}, #{len}, #{value})")
      in [:call, name, _, line] then raise ParseError.new("cannot assign to #{name}()", line)
      in [:cond, test, then_place, else_place, _]
        "(#{cond(test)} ? (#{assign_to(then_place, value)}) : (#{assign_to(else_place, value)}))"
      # (my $t = $s) =~ s/// works on $t after the copy.
      in [:assign, _, target, _, _] then assign_to(target, value)
      else raise ParseError.new("cannot assign to #{lhs[0]}", Node.line(lhs))
      end
    end

    def slice_assign(lhs, rhs)
      t = temp
      case lhs
      in [:slice, name, indexes, _]
        "(#{t} = #{list(rhs)}; #{list(indexes)}.each_with_index { |_i, _n| #{R}.set_elem(#{name}, _i, #{t}[_n]) })"
      in [:hslice, name, keys, _]
        "(#{t} = #{list(rhs)}; #{list(keys)}.each_with_index { |_k, _n| #{R}.hset(#{name}, _k, #{t}[_n]) })"
      end
    end

    def deref_assign(lhs, rhs)
      case lhs
      in [:deref, "@", ref, _] then "#{R}.replace_array(#{viv(ref, :array)}, #{list(rhs)})"
      in [:deref, "%", ref, _] then "#{R}.replace_hash(#{viv(ref, :hash)}, #{list(rhs)})"
      else assign_to(lhs, expr(rhs))
      end
    end

    # The Array or Hash a reference expression points to, creating it when
    # the expression is a place that still holds undef (autovivification).
    def viv(base, kind)
      fn = kind == :array ? "aref" : "href"
      if base in [:var, _, :scalar, _] | [:elem | :helem | :index | :hindex, *]
        "#{R}.#{fn}(#{assign_to(base, "#{R}.ensure_ref(#{expr(base)}, :#{kind})")})"
      else
        "#{R}.#{fn}(#{expr(base)})"
      end
    end

    def key(k)
      (k in [:str, value, _]) ? ruby_string(value) : "#{R}.key(#{expr(k)})"
    end

    # ---- references ------------------------------------------------------

    def make_ref(t)
      case t
      in [:var, name, :array | :hash, _] then "#{R}::Ref.new(#{name})"
      in [:var, name, _, _] then "#{R}::ScalarRef.new(lambda { #{name} }, lambda { |_v| #{name} = _v })"
      in [:deref, "@", ref, _] then "#{R}::Ref.new(#{viv(ref, :array)})"
      in [:deref, _, ref, _] then "#{R}::Ref.new(#{viv(ref, :hash)})"
      in [:funcref, name, _] then code_ref(name)
      in [:elem | :helem | :index | :hindex, *]
        "#{R}::ScalarRef.new(lambda { #{expr(t)} }, lambda { |_v| #{assign_to(t, "_v")} })"
      in [:list, items, _] then "#{R}.list_ret(#{items.map { |x| make_ref(x) }.join(", ")})"
      in [:anon_sub, *] then expr(t)
      else "#{R}::ScalarRef.new(lambda { #{expr(t)} }, nil)"
      end
    end

    def code_ref(name)
      return "#{R}.sub_ref(#{name.inspect})" if name.include?("::")
      "lambda { |*_a| #{Resolver.sub_name(name)}(*_a) }"
    end

    # The lambda is stored in a variable first so __SUB__ inside can name it.
    def anon_sub(e)
      e => [:anon_sub, block, _]
      was = @in_sub
      loops = @loops
      @in_sub = true
      @loops = []
      me = temp
      (@self_subs ||= []).push(me)
      body = block_body(with_implicit_return(block), 1)
      @self_subs.pop
      @in_sub = was
      @loops = loops
      "(#{me} = nil; #{me} = lambda { |*_args|\n#{body}\n})"
    end

    def deref(e)
      e => [:deref, sigil, ref, _]
      inner = expr(ref)
      case sigil
      when "@" then "#{R}.aref(#{inner}).size"
      when "%" then "#{R}.href(#{inner}).size"
      when "$#" then "(#{R}.aref(#{inner}).size - 1)"
      else "#{R}.sref(#{inner}).get"
      end
    end

    def method_call(e)
      e => [:method, invocant, name, method_args, _]
      a = method_args.empty? ? "" : ", " + args(method_args)
      code = "#{R}.call_method(#{expr(invocant)}, #{name.inspect}#{a})"
      alias_call?(e) ? aliased(e, code) : code
    end

    # ---- regular expressions --------------------------------------------

    def pattern(p)
      case p
      in [:str, value, _] then ruby_string(value)
      in [:interp, parts, _]
        body = ""
        parts.each do |part|
          body += (part in [:str, text, _]) ? escape(text) : "\#{#{R}.pattern_str(#{expr(part)})}"
        end
        "\"#{body}\""
      else "#{R}.pattern_str(#{expr(p)})"
      end
    end

    # A :match or :qr node: [kind, pattern, flags, line].
    def regex(m)
      m => [_, pat, flags, *]
      "#{R}.re(#{pattern(pat)}, #{flags.inspect})"
    end

    def bind_cond(e)
      e => [:bind, op, target, r, line]
      c = case r
          in [:match, _, flags, _] then "#{R}.match#{flags.include?("g") ? "_g" : ""}?(#{expr(target)}, #{regex(r)})"
          in [:subst | :trans, *] then "#{R}.truthy?(#{bind([:bind, "=~", target, r, line])})"
          else "#{R}.match?(#{expr(target)}, #{R}.re(#{R}.pattern_str(#{expr(r)}), \"\"))"
          end
      op == "!~" ? "!#{c}" : c
    end

    def bind(e)
      e => [:bind, _, target, r, line]
      case r
      in [:subst, pat, replacement, flags, _]
        repl = (replacement in [:code, code, _]) ? expr(code) : expr(replacement)
        call = "#{R}.subst(#{expr(target)}, #{regex([:match, pat, flags, line])}, #{flags.include?("g")}) { #{repl} }"
        return call + "[0]" if flags.include?("r")
        t = temp
        return "(#{t} = #{call}; #{assign_to(target, "#{t}[0]")}; #{t}[1])" if lvalue?(target)
        "#{call}[1]"
      in [:trans, from, to, flags, _]
        t = temp
        call = "#{R}.tr(#{expr(target)}, #{from.inspect}, #{to.inspect}, #{flags.inspect})"
        return "#{call}[0]" if flags.include?("r")
        return "(#{t} = #{call}; #{assign_to(target, "#{t}[0]")}; #{t}[1])" if lvalue?(target)
        "#{call}[1]"
      else
        "#{R}.bool_val(#{bind_cond(e)})"
      end
    end

    def lvalue?(t)
      t in [:var | :elem | :helem | :index | :hindex | :my | :our | :local | :assign, *]
    end

    # m//g in scalar context walks the string; in list context every match.
    def match_list(target, m)
      m => [_, _, flags, *]
      "#{R}.match_list(#{target}, #{regex(m)}, #{flags.include?("g")})"
    end

    def readline(e)
      e => [:readline, handle, _]
      "#{R}.readline(#{handle.is_a?(String) ? ruby_string(handle) : expr(handle)})"
    end

    def fh(e)
      e => [:fh, name, _]
      name.is_a?(String) ? ruby_string(name) : expr(name)
    end

    # ---- lists -----------------------------------------------------------

    # A Ruby Array holding the Perl list the node stands for.
    def list(e)
      case e[0]
      when :temp_value then e[1]
      when :list
        items = e[1]
        return "[]" if items.empty?
        return list(items[0]) if items.size == 1 && listy?(items[0])
        return "[#{items.map { |i| expr(i) }.join(", ")}]" unless items.any? { |i| listy?(i) }
        "#{R}.flatten_list(#{items.map { |i| listy?(i) ? list(i) : expr(i) }.join(", ")})"
      when :range
        if int?(e[1]) && int?(e[2])
          "(#{expr(e[1])}..#{expr(e[2])}).to_a"
        else
          "#{R}.range(#{expr(e[1])}, #{expr(e[2])})"
        end
      when :var
        case e[2]
        when :array then e[1]
        when :hash then "#{R}.hash_list(#{e[1]})"
        else "[#{e[1]}]"
        end
      when :slice then "#{list(e[2])}.map { |_i| #{R}.elem(#{e[1]}, _i) }"
      when :aslice_ref then "#{list(e[2])}.map { |_i| #{R}.elem(#{R}.aref(#{expr(e[1])}), _i) }"
      when :hslice_ref then "#{list(e[2])}.map { |_k| #{R}.hget(#{R}.href(#{expr(e[1])}), _k) }"
      when :kvslice then "#{R}.kv_slice(#{e[1]}, #{list(e[2])})"
      when :kvslice_index then "#{R}.kv_slice_index(#{e[1]}, #{list(e[2])})"
      when :hslice then "#{list(e[2])}.map { |_k| #{R}.hget(#{e[1]}, _k) }"
      when :lslice then "#{R}.lslice(#{list(e[1])}, #{list(e[2])})"
      when :deref
        case e[1]
        when "@" then "#{R}.aref(#{expr(e[2])})"
        when "%" then "#{R}.hash_list(#{R}.href(#{expr(e[2])}))"
        else "[#{expr(e)}]"
        end
      when :binop
        return "#{R}.list_repeat(#{list(e[2])}, #{expr(e[3])})" if e[1] == "x" && e[2][0] == :list
        "[#{expr(e)}]"
      when :call
        return list_call(e) if LIST_CALLS.include?(e[1]) && !@user_subs[e[1]]
        return "#{R}.list_of(#{call(e, :list)})" if user_sub_call?(e)
        return call(e) if e[1] == "indexed" || e[1] == "builtin::indexed"
        "[#{call(e)}]"
      when :method then "#{R}.list_of(#{method_call(e)})"
      when :call_ref then "#{R}.list_of(#{R}.call_code(#{expr(e[1])}#{e[2].empty? ? "" : ", " + args(e[2])}))"
      when :bind
        r = e[3]
        return match_list(expr(e[2]), r) if r[0] == :match && e[1] == "=~"
        "[#{expr(e)}]"
      when :match then match_list("$ppism_topic", e)
      when :readline then "#{R}.readlines(#{e[1].is_a?(String) ? ruby_string(e[1]) : expr(e[1])})"
      when :assign
        return "(#{stmt_expr(e)})" if list_lhs?(e[2]) || (e[2][0] == :var && e[2][2] != :scalar)
        "[#{expr(e)}]"
      when :my, :mylist
        vars = e[1]
        return vars[0][2] == :hash ? "#{R}.hash_list(#{vars[0][1]})" : vars[0][1] if vars.size == 1 && vars[0][2] != :scalar
        "[#{expr(e)}]"
      when :cond then "(#{cond(e[1])} ? #{list(e[2])} : #{list(e[3])})"
      when :do_block, :eval_block then "#{R}.list_of(#{expr(e)})"
      else
        "[#{expr(e)}]"
      end
    end

    LIST_CALLS = ["reverse", "sort", "map", "grep", "keys", "values", "each", "split", "splice",
                  "shuffle", "uniq", "readline", "localtime", "delete"]

    def listy?(e)
      case e[0]
      when :var then e[2] == :array || e[2] == :hash
      when :temp_value then true
      when :list, :range, :slice, :hslice, :lslice, :method, :call_ref, :aslice_ref, :hslice_ref, :kvslice, :kvslice_index then true
      when :deref then e[1] == "@" || e[1] == "%"
      when :call then (LIST_CALLS.include?(e[1]) && !@user_subs[e[1]] && list_call_ok?(e)) || user_list_call?(e) ||
                      ((e[1] == "indexed" || e[1] == "builtin::indexed") && !@user_subs[e[1]])
      when :bind then e[3][0] == :match && e[1] == "=~"
      when :match then true
      when :readline then false
      when :binop then e[1] == "x" && e[2][0] == :list
      when :my, :mylist then e[1].size == 1 && e[1][0][2] != :scalar
      when :assign then list_lhs?(e[2]) || (e[2][0] == :var && e[2][2] != :scalar)
      when :cond then listy?(e[2]) || listy?(e[3])
      else false
      end
    end

    def list_call_ok?(e)
      e[1] != "delete" || e[2][0] && (e[2][0][0] == :hslice || e[2][0][0] == :slice)
    end

    # Perl copies on @b = @a; a bare Ruby assignment would share the Array.
    def list_copy(e)
      s = list(e)
      inner = e[0] == :list && e[1].size == 1 ? e[1][0] : e
      (inner[0] == :var && inner[2] == :array) || (inner[0] == :deref && inner[1] == "@") ? "#{s}.dup" : s
    end

    # Arguments spread into a Ruby call: arrays and ranges are splatted.
    def args(items)
      items.map { |i| listy?(i) ? "*#{list(i)}" : expr(i) }.join(", ")
    end

    # The Array a push/pop/shift/splice works on.
    def array_place(node)
      return @in_sub ? "_args" : "ARGV" if node.nil?
      case node[0]
      when :var then node[1]
      when :deref then viv(node[2], :array)
      when :my then node[1][0][1]
      else "#{R}.aref(#{expr(node)})"
      end
    end

    def hash_place(node)
      case node[0]
      when :var then node[2] == :array ? "#{R}.array_as_hash(#{node[1]})" : node[1]
      when :deref then node[1] == "@" ? "#{R}.array_as_hash(#{viv(node[2], :array)})" : viv(node[2], :hash)
      else "#{R}.href(#{expr(node)})"
      end
    end

    def block_fn(fn)
      return "#{Resolver.sub_name(fn[1])}()" if fn[0] == :funcref
      body = block_body(fn[1], 1)
      body
    end

    def list_call(e)
      name = e[1]
      a = e[2]
      case name
      when "reverse" then "#{list([:list, a, e[-1]])}.reverse"
      when "sort"
        if a[0] && (a[0][0] == :block_fn || a[0][0] == :funcref)
          return "#{R}.sort_by_block(#{list([:list, a[1..-1], e[-1]])}) {\n#{block_fn(a[0])}\n}"
        end
        "#{R}.sort(#{list([:list, a, e[-1]])})"
      when "map" then "#{R}.map(#{list([:list, a[1..-1], e[-1]])}) {\n#{list_block(a[0])}\n}"
      when "grep" then "#{R}.grep(#{list([:list, a[1..-1], e[-1]])}) {\n#{cond_block(a[0])}\n}"
      when "keys" then "#{hash_place(a[0])}.keys"
      when "values" then "#{hash_place(a[0])}.values"
      when "each" then "#{R}.each_pair(#{hash_place(a[0])})"
      when "split" then split_call(a)
      when "splice"
        rest = a[1..-1].map { |x| expr(x) }
        "#{R}.splice(#{array_place(a[0])}#{rest.empty? ? "" : ", " + args(a[1..-1])})"
      when "delete" then "#{list(a[0])}.map { |_k| #{a[0][0] == :hslice ? "#{a[0][1]}.delete(#{R}.key(_k))" : "nil"} }"
      when "readline" then "#{R}.readlines(#{expr(a[0])})"
      when "localtime" then "#{R}.localtime(#{a.empty? ? "nil" : expr(a[0])})"
      when "wantarray" then "[#{R}.wantarray]"
      else list_util(name, a, e[-1])
      end
    end

    # The last statement of a map block is a list.
    def list_block(fn)
      return "[#{Resolver.sub_name(fn[1])}()]" if fn[0] == :funcref
      stmts = fn[1][1]
      return "[]" if stmts.empty?
      init = stmts[0...-1]
      last = stmts[-1]
      pre = init.empty? ? "" : capture(1) { emit_stmts(init, 1) } + "\n"
      pre + "  " + list(last)
    end

    def cond_block(fn)
      stmts = fn[1][1]
      return "false" if stmts.empty?
      init = stmts[0...-1]
      pre = init.empty? ? "" : capture(1) { emit_stmts(init, 1) } + "\n"
      pre + "  " + cond(stmts[-1])
    end

    def split_call(a)
      pat = a[0]
      re = if pat.nil?
             "\" \""
           elsif pat[0] == :match
             regex(pat)
           elsif pat[0] == :str && pat[1] == " "
             "\" \""
           elsif pat[0] == :str
             "#{R}.re(#{R}.quotemeta(#{ruby_string(pat[1])}), \"\")"
           else
             "#{R}.re(#{R}.pattern_str(#{expr(pat)}), \"\")"
           end
      str = a[1] ? expr(a[1]) : "$ppism_topic"
      limit = a[2] ? expr(a[2]) : "0"
      "#{R}.split(#{re}, #{str}, #{limit})"
    end

    # List::Util::sum0(...) is the same call as an imported sum0(...); the
    # name is made bare once here so the scalar and the list paths both see
    # it. A program's own sub named List::Util::sum0 is not looked for: the
    # resolver, which knows the program's subs, has not run yet here.
    def unqualify_list_util(node)
      return unless node.is_a?(Array)
      if node[0] == :call && node[1].is_a?(String) && node[1].start_with?("List::Util::") &&
         LIST_UTIL.include?(node[1][12..-1])
        node[1] = node[1][12..-1]
      end
      node.each { |child| unqualify_list_util(child) }
    end

    def list_util(name, a, l)
      if a[0] && a[0][0] == :block_fn
        items = list([:list, a[1..-1], l])
        case name
        when "first" then return "#{R}.lu_first(#{items}) {\n#{cond_block(a[0])}\n}"
        when "any" then return "#{R}.bool_val(#{R}.lu_any(#{items}) {\n#{cond_block(a[0])}\n})"
        when "all" then return "#{R}.bool_val(#{R}.lu_all(#{items}) {\n#{cond_block(a[0])}\n})"
        when "none" then return "#{R}.bool_val(!#{R}.lu_any(#{items}) {\n#{cond_block(a[0])}\n})"
        when "reduce" then return "#{R}.lu_reduce(#{items}) {\n#{block_fn(a[0])}\n}"
        end
      end
      "#{R}.lu_#{name}(#{list([:list, a, l])})"
    end

    def call(e, ctx = :scalar)
      code = plain_call(e, ctx)
      alias_call?(e) ? aliased(e, code) : code
    end

    def plain_call(e, ctx)
      name = e[1]
      a = e[2]
      name = name[9..-1] if name.start_with?("builtin::")
      name = name[6..-1] if name.start_with?("CORE::")
      if name == "__SUB__"
        return (@self_subs || [])[-1] || "nil"
      end
      return "#{R}.bi_#{name}(#{args(a)})" if BUILTIN_MODULE.include?(name) && !@user_subs[name]
      return "#{R}.call_sub(#{name.inspect}#{a.empty? ? "" : ", " + args(a)})" if name.include?("::") && !@user_subs[name].is_a?(String)
      # Perl's builtins win over a sub of the same name (sub push in a class).
      if @user_subs[name] && !BUILTINS.include?(name)
        target = @user_subs[name].is_a?(String) ? @user_subs[name] : nil
        return "#{R}.call_sub(#{target.inspect}#{a.empty? ? "" : ", " + args(a)})" if target
        return "#{R}.in_context(#{ctx == :list}) { #{Resolver.sub_name(name)}(#{args(a)}) }" if @want
        return "#{Resolver.sub_name(name)}(#{args(a)})"
      end
      return "#{list_call(e)}.size" if ["grep", "map", "keys", "values"].include?(name)
      return "#{R}.scalar_of(#{list_call(e)})" if ["each", "splice", "localtime"].include?(name)
      return "#{R}.scalar_reverse(#{list([:list, a, e[-1]])})" if name == "reverse"
      return "#{R}.sort(#{list([:list, a, e[-1]])}).size" if name == "sort"
      return list_call(e) + ".size" if name == "split"
      return list_util(name, a, e[-1]) if LIST_UTIL.include?(name)
      builtin(name, a, e)
    end

    def first_arg(a)
      a.empty? ? "$ppism_topic" : expr(a[0])
    end

    def builtin(name, a, e)
      case name
      when "print", "say", "printf"
        if a[0] && a[0][0] == :fh
          rest = a[1..-1]
          return "#{R}.#{name}_to(#{fh(a[0])}#{rest.empty? ? (name == "printf" ? "" : ", $ppism_topic") : ", " + args(rest)})"
        end
        return "#{R}.#{name}($ppism_topic)" if a.empty? && name != "printf"
        "#{R}.#{name}(#{args(a)})"
      when "sprintf" then "#{R}.sprintf(#{args(a)})"
      when "undef"
        return "nil" if a.empty?
        t = a[0]
        return "#{t[1]} = []" if t[0] == :var && t[2] == :array
        return "#{t[1]} = {}" if t[0] == :var && t[2] == :hash
        assign_to(t, "nil")
      when "join" then "#{R}.join(#{args(a)})"
      when "push" then "#{R}.push(#{array_place(a[0])}#{a.size > 1 ? ", " + args(a[1..-1]) : ""})"
      when "unshift" then "#{R}.unshift(#{array_place(a[0])}#{a.size > 1 ? ", " + args(a[1..-1]) : ""})"
      when "pop" then "#{array_place(a[0])}.pop"
      when "shift" then "#{array_place(a[0])}.shift"
      when "scalar" then scalar_value(a[0])
      when "length" then "#{R}.length(#{first_arg(a)})"
      when "lc" then "#{R}.str(#{first_arg(a)}).downcase"
      when "uc" then "#{R}.str(#{first_arg(a)}).upcase"
      when "fc" then "#{R}.str(#{first_arg(a)}).downcase"
      when "lcfirst" then "#{R}.lcfirst(#{first_arg(a)})"
      when "ucfirst" then "#{R}.ucfirst(#{first_arg(a)})"
      when "quotemeta" then "#{R}.quotemeta(#{first_arg(a)})"
      when "int" then "#{R}.int(#{first_arg(a)})"
      when "abs" then "#{R}.num(#{first_arg(a)}).abs"
      when "sqrt", "exp", "log", "sin", "cos" then "#{R}.#{name}(#{first_arg(a)})"
      when "atan2" then "#{R}.atan2(#{args(a)})"
      when "hex", "oct", "chr", "ord" then "#{R}.#{name}(#{first_arg(a)})"
      when "rand" then "#{R}.rand(#{a.empty? ? "1" : expr(a[0])})"
      when "srand" then "#{R}.srand(#{a.empty? ? "nil" : expr(a[0])})"
      when "time" then "#{R}.time"
      when "defined"
        return "#{R}.bool_val(#{@user_subs[a[0][1]] ? "true" : "false"})" if a[0] && a[0][0] == :funcref
        return "#{R}.bool_val(!#{array_place(a[0])}.empty?)" if a[0] && a[0][0] == :var && a[0][2] == :array
        "#{R}.bool_val(!(#{first_arg(a)}).nil?)"
      when "exists" then exists_call(a[0])
      when "delete" then delete_call(a[0])
      when "die" then "raise(#{R}.die_error(#{e[-1]}#{a.empty? ? "" : ", " + args(a)}))"
      when "warn" then "#{R}.warn(#{e[-1]}#{a.empty? ? "" : ", " + args(a)})"
      when "ref" then "#{R}.ref(#{first_arg(a)})"
      when "bless" then "#{R}.bless(#{expr(a[0])}, #{expr(a[1])})"
      when "substr"
        return "(#{assign_to(a[0], "#{R}.substr_replace(#{expr(a[0])}, #{expr(a[1])}, #{expr(a[2])}, #{expr(a[3])})")}; #{R}.last_substr)" if a.size == 4
        "#{R}.substr(#{expr(a[0])}, #{expr(a[1])}#{a[2] ? ", " + expr(a[2]) : ""})"
      when "index", "rindex" then "#{R}.#{name}(#{args(a)})"
      when "chomp", "chop"
        return "#{R}.#{name}_count(#{first_arg(a)})" if a.empty? || !lvalue?(a[0])
        target = a[0][0] == :assign ? a[0][2] : a[0]
        target = target[1][0] if [:my, :our, :local].include?(target[0])
        t = temp
        pre = a[0][0] == :assign ? "#{expr(a[0])}; " : ""
        "(#{pre}#{t} = #{R}.#{name}_split(#{expr(target)}); #{assign_to(target, "#{t}[0]")}; #{t}[1])"
      when "exit" then "#{R}.exit(#{a.empty? ? "0" : expr(a[0])})"
      when "wantarray" then "#{R}.wantarray"
      when "eval"
        "#{R}.eval_perl(#{a.empty? ? "$ppism_topic" : expr(a[0])}, binding)"
      when "open"
        target = a[0][0] == :my ? a[0][1][0] : a[0]
        "#{R}.bool_val(!(#{assign_to(target, "#{R}.open(#{args(a[1..-1])})")}).nil?)"
      when "tie"
        # The variable is given a TiedHash, whose element operations call the
        # class's FETCH / STORE / FIRSTKEY ...; tie returns the tied object.
        target = a[0][0] == :my ? a[0][1][0] : a[0]
        unless target[0] == :var && target[2] == :hash
          raise ParseError.new("tie of anything but a hash variable is not supported", e[-1])
        end
        # Not assign_to: it rebuilds a hash from a list, which would drop the tie.
        "(#{target[1]} = #{R}.tie_hash(#{args(a[1..-1])})).tied_object"
      when "close" then "#{R}.close(#{expr(a[0])})"
      when "eof" then "#{R}.bool_val(#{R}.eof?(#{a.empty? ? "\"STDIN\"" : expr(a[0])}))"
      when "readline" then "#{R}.readline(#{expr(a[0])})"
      when "binmode", "local", "lock" then "1"
      when "sprintf" then "#{R}.sprintf(#{args(a)})"
      else "#{Resolver.sub_name(name)}(#{args(a)})"
      end
    end

    def exists_call(t)
      case t[0]
      when :helem then "#{R}.bool_val(#{t[1]}.key?(#{key(t[2])}))"
      when :hindex then "#{R}.bool_val(#{R}.href(#{expr(t[1])}).key?(#{key(t[2])}))"
      when :elem then "#{R}.bool_val(#{R}.exists_elem(#{t[1]}, #{expr(t[2])}))"
      when :index then "#{R}.bool_val(#{R}.exists_elem(#{R}.aref(#{expr(t[1])}), #{expr(t[2])}))"
      when :call then "#{R}.bool_val(#{@user_subs[t[1]] ? "true" : "false"})"
      else "#{R}.bool_val(!(#{expr(t)}).nil?)"
      end
    end

    def delete_call(t)
      case t[0]
      when :helem then "#{t[1]}.delete(#{key(t[2])})"
      when :hindex then "#{R}.href(#{expr(t[1])}).delete(#{key(t[2])})"
      when :elem then "#{R}.delete_elem(#{t[1]}, #{expr(t[2])})"
      when :index then "#{R}.delete_elem(#{R}.aref(#{expr(t[1])}), #{expr(t[2])})"
      when :hslice then "#{list(t[2])}.map { |_k| #{t[1]}.delete(#{R}.key(_k)) }.last"
      else raise ParseError.new("cannot delete #{t[0]}", t[-1])
      end
    end

    # ---- strings ---------------------------------------------------------

    def interp(parts)
      body = ""
      parts.each do |p|
        if p[0] == :str
          body += escape(p[1])
        elsif listy?(p) && !(p[0] == :call && user_sub_call?(p))
          body += "\#{#{R}.interp_array(#{list(p)})}"
        elsif int?(p)
          body += "\#{#{expr(p)}}"
        else
          body += "\#{#{R}.str(#{expr(p)})}"
        end
      end
      "\"#{body}\""
    end

    def ruby_string(s)
      "\"#{escape(s)}\""
    end

    def escape(s)
      out = ""
      s.each_char do |c|
        out += case c
               when "\\" then "\\\\"
               when "\"" then "\\\""
               when "#" then "\\#"
               when "\n" then "\\n"
               when "\t" then "\\t"
               when "\r" then "\\r"
               when "\e" then "\\e"
               when "\0" then "\\0"
               when "\a" then "\\a"
               when "\f" then "\\f"
               else c
               end
      end
      out
    end

    def int?(e)
      IntInference.int_expr?(e, @ints)
    end
  end
end

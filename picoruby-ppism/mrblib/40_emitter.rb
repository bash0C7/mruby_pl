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
                "readline", "eval", "quotemeta", "sprintf", "local", "lock", "fc", "uc", "binmode"]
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
      # Perl defines every sub before the program runs; Ruby defines a method
      # when execution reaches `def`, so the subs go first.
      subs.each { |s| emit_stmt(s, 0) }
      emit_stmts(rest, 0)
      # On the first line, so the Ruby lines still match the Perl lines.
      @out = "#{@preamble}; " + @out unless @preamble.empty?
      @out += "\n" unless @out.end_with?("\n")
      @out
    end

    private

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
      emit_stmts(block[1], depth)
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
        if s[0] == :defer
          # The rest of the block runs first; the deferred block on the way out.
          put_line(d, "begin", s[-1])
          emit_stmts(stmts[(i + 1)..-1], d + 1)
          put_line(d, "ensure")
          emit_block(s[1], d + 1)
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
    def with_implicit_return(block)
      stmts = block[1]
      return block if stmts.empty? || NOT_VALUES.include?(stmts[-1][0]) || local_target(stmts[-1])
      [:block, stmts[0...-1] + [[:implicit_return, stmts[-1], stmts[-1][-1]]], block[2]]
    end

    def local_target(s)
      return s[1] if s[0] == :local
      return s[2][1] if s[0] == :assign && s[2][0] == :local
      nil
    end

    def emit_local(s, targets, rest, d)
      saves = targets.map { |t| [t, temp] }
      saves.each { |t, v| put_line(d, "#{v} = #{expr(t)}", s[-1]) }
      put_line(d, "begin")
      if s[0] == :assign
        if targets.size == 1
          put_line(d + 1, assign_op(s[1], targets[0], s[3]))
        else
          put_line(d + 1, list_assign(targets, s[3]))
        end
      else
        targets.each { |t| put_line(d + 1, assign_to(t, t[0] == :var && t[2] == :array ? "[]" : (t[0] == :var && t[2] == :hash ? "{}" : "nil"))) }
      end
      emit_stmts(rest, d + 1)
      put_line(d, "ensure")
      saves.each { |t, v| put_line(d + 1, assign_to(t, v)) }
      put_line(d, "end")
    end

    def emit_stmt(s, d)
      l = s[-1]
      case s[0]
      when :sub
        if s[1].include?("::")
          put_line(d, "#{R}.defsub(#{s[1].inspect}, lambda do |*_args|", l)
        else
          put_line(d, "def #{s[1]}(*_args)", l)
        end
        was = @in_sub
        loops = @loops
        @in_sub = true
        @loops = []
        if @alias_subs[s[1]]
          put_line(d + 1, "begin")
          emit_block(with_implicit_return(s[2]), d + 2)
          put_line(d + 1, "ensure")
          put_line(d + 2, "#{R}.last_args = _args")
          put_line(d + 1, "end")
        else
          emit_block(with_implicit_return(s[2]), d + 1)
        end
        @in_sub = was
        @loops = loops
        put_line(d, s[1].include?("::") ? "end)" : "end")
      when :implicit_return
        put_line(d, return_value(s[1]), l)
      when :class then emit_class(s, d, l)
      when :if
        s[1].each_with_index do |clause, i|
          put_line(d, "#{i == 0 ? "if" : "elsif"} #{cond(clause[0])}", i == 0 ? l : nil)
          emit_block(clause[1], d + 1)
        end
        if s[2]
          put_line(d, "else")
          emit_block(s[2], d + 1)
        end
        put_line(d, "end")
      when :while
        c = s[1][0] == :readline ? "!($ppism_topic = #{readline(s[1])}).nil?" : cond(s[1])
        loop_body(d, "while #{c}", l, s[2], [:plain])
      when :cfor
        put_line(d, stmt_expr(s[1]), l) if s[1]
        step = s[3] ? stmt_expr(s[3]) : nil
        loop_body(d, "while #{s[2] ? cond(s[2]) : "true"}", s[1] ? nil : l, s[4], step ? [:step, step] : [:plain], step)
      when :foreach then emit_foreach(s, d, l)
      when :label
        @label = s[1]
        emit_stmt(s[2], d)
        @label = nil
      when :bare_block
        loop_body(d, "1.times do", l, s[1], [:plain])
      when :do_while
        put_line(d, "begin", l)
        @loops.push([:plain])
        emit_block(s[1], d + 1)
        @loops.pop
        put_line(d, "end while #{cond(s[2])}")
      when :or, :and
        ctl = s[2]
        if [:return, :last, :next, :redo].include?(ctl[0])
          # EXPR or return / EXPR and last: a Ruby modifier, since a jump
          # cannot be a value inside an expression.
          code = ctl[0] == :return ? "return #{return_value(ctl[1])}" : loop_control(ctl)
          put_line(d, "#{code} #{s[0] == :or ? "unless" : "if"} #{cond(s[1])}", l)
        else
          put_line(d, stmt_expr(s), l)
        end
      when :return
        put_line(d, "return #{return_value(s[1])}", l)
      when :last, :next, :redo
        put_line(d, loop_control(s), l)
      when :package, :package_name
        nil
      when :package_block
        emit_block(s[2], d)
      when :yada
        put_line(d, "raise #{R}::Die.new(\"Unimplemented at - line #{l}.\\n\")", l)
      when :try
        put_line(d, "begin", l)
        emit_block(s[1], d + 1)
        put_line(d, "rescue #{R}::Die, StandardError => _e")
        put_line(d + 1, "#{s[2][1]} = #{R}.die_value(_e)")
        emit_block(s[3], d + 1)
        if s.size == 6
          put_line(d, "ensure")
          emit_block(s[4], d + 1)
        end
        put_line(d, "end")
      else
        put_line(d, stmt_expr(s), l)
      end
    end

    # class NAME { field ...; method ...; ADJUST ... } (5.38): a constructor
    # NAME::new and one sub per method. Inside them the fields are Ruby
    # locals, loaded from the object at the start and stored back at the end.
    def emit_class(s, d, l)
      name, fields, members = s[1], s[2], s[3]
      put_line(d, "#{R}.defsub(#{(name + "::new").inspect}, lambda do |*_args|", l)
      put_line(d + 1, "_self = #{R}.bless(#{R}::Ref.new({}), _args.shift)")
      put_line(d + 1, "_params = #{R}.hash_from(_args)")
      fields.each do |f|
        local, key, kind, attrs, default = f
        init = default ? (kind == :scalar ? expr(default) : list(default)) : (kind == :array ? "[]" : (kind == :hash ? "{}" : "nil"))
        init = "#{R}.hash_from(#{init})" if kind == :hash && default
        if attrs.include?("param")
          put_line(d + 1, "#{local} = _params.key?(#{key.inspect}) ? _params[#{key.inspect}] : #{init}")
        else
          put_line(d + 1, "#{local} = #{init}")
        end
      end
      members.select { |m| m[0] == :adjust }.each { |m| emit_block(m[1], d + 1) }
      fields.each { |f| put_line(d + 1, "_self.target[#{f[1].inspect}] = #{f[0]}") }
      put_line(d + 1, "_self")
      put_line(d, "end)")
      fields.each do |f|
        next unless f[3].include?("reader")
        put_line(d, "#{R}.defsub(#{(name + "::" + f[1]).inspect}, lambda { |*_args| _args[0].target[#{f[1].inspect}] })")
      end
      members.each do |m|
        next unless m[0] == :method_def
        put_line(d, "#{R}.defsub(#{(name + "::" + m[1]).inspect}, lambda do |*_args|", m[-1])
        put_line(d + 1, "_self = _args.shift")
        fields.each { |f| put_line(d + 1, "#{f[0]} = _self.target[#{f[1].inspect}]") }
        put_line(d + 1, "begin")
        was = @in_sub
        @in_sub = true
        emit_block(with_implicit_return(m[2]), d + 2)
        @in_sub = was
        put_line(d + 1, "ensure")
        fields.each { |f| put_line(d + 2, "_self.target[#{f[1].inspect}] = #{f[0]}") }
        put_line(d + 1, "end")
        put_line(d, "end)")
      end
      emit_stmts(members.reject { |m| m[0] == :method_def || m[0] == :adjust }, d)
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

    def loop_control(s)
      loop = @loops[-1] || [:plain]
      if s.size == 3
        if s[0] == :redo
          # Restarting an outer loop's body from inside an inner one has no
          # Ruby jump to land on.
          return "redo" if loop[0] == :labelled && loop[1] == s[1]
          raise ParseError.new("redo #{s[1]} from an inner loop is not supported", s[-1])
        end
        return "throw :#{s[1]}_#{s[0] == :last ? "last" : "next"}"
      end
      # Ruby's redo restarts the body of a while or a block just as Perl's
      # does, skipping the condition and the step.
      return "redo" if s[0] == :redo
      if loop[0] == :labelled
        return s[0] == :last ? "throw :#{loop[1]}_last" : "next"
      end
      return "break" if s[0] == :last
      case loop[0]
      when :step then "#{loop[1]}; next"
      when :alias then "next #{loop[1]}"
      else "next"
      end
    end

    def emit_foreach(s, d, l)
      if s[1][0] == :mylist
        names = s[1][1].map { |v| v[1] }
        loop_body(d, "#{list(s[2])}.each_slice(#{names.size}) do |#{names.join(", ")}|", l, s[3], [:plain])
        return
      end
      var = s[1][0] == :my ? s[1][1][0] : s[1]
      if var[1] == "$ppism_topic"
        # A global loop variable ($_): set it per element, write it back so
        # the element is aliased, and restore it afterwards (Perl localizes).
        loop_body(d, "#{R}.each_topic(#{foreach_source(s[2])}) do", l, s[3], [:plain])
      elsif var[1].start_with?("$")
        g = var[1]
        loop_body(d, "#{R}.each_global(#{foreach_source(s[2])}, lambda { #{g} }, lambda { |v| #{g} = v }) do", l, s[3], [:plain])
      elsif s[2][0] == :var && s[2][2] == :array && writes_var?(s[3], var[1])
        # Perl aliases the loop variable to each element; map! writes the
        # value back, so the body ends with the variable and next passes it.
        loop_body(d, "#{s[2][1]}.map! do |#{var[1]}|", l, s[3], [:alias, var[1]], nil, var[1])
      else
        loop_body(d, "#{list(s[2])}.each do |#{var[1]}|", l, s[3], [:plain])
      end
    end

    # The array itself when there is one, so element writes go back to it.
    def foreach_source(e)
      return e[1] if e[0] == :var && e[2] == :array
      return "#{R}.aref(#{expr(e[2])})" if e[0] == :deref && e[1] == "@"
      list(e)
    end

    # An expression used as a statement: its value is dropped, which lets
    # ++ and compound assignment take their simplest Ruby form.
    def stmt_expr(e)
      case e[0]
      when :postfix, :unop
        if e[1] == "++" || e[1] == "--"
          return incdec_stmt(e[1], e[2])
        end
      when :my, :mylist
        return e[1].map { |v| "#{v[1]} = #{empty_value_of(v)}" }.join("; ")
      when :our
        return "nil"
      when :state
        inits = e[1].map { |v| v[2] == :scalar ? nil : "#{v[1]} ||= #{empty_value_of(v)}" }.compact
        return inits.empty? ? "nil" : inits.join("; ")
      when :assign
        return list_assign(e[2][1], e[3]) if list_lhs?(e[2])
        # As a statement the count is not needed: keep the plain assignment.
        return assign(e)
      end
      expr(e)
    end

    def empty_value_of(v)
      return "[]" if v[2] == :array
      return "{}" if v[2] == :hash
      "nil"
    end

    def incdec_stmt(op, target)
      sign = op == "++" ? "+" : "-"
      if target[0] == :var && int?(target)
        "#{target[1]} #{sign}= 1"
      elsif op == "++"
        assign_to(target, "#{R}.incr(#{expr(target)})")
      else
        assign_to(target, "#{R}.sub(#{expr(target)}, 1)")
      end
    end

    # return (a, b) gives a ListValue and return @x a copy of the Array, so a
    # call in scalar context can tell "last element" from "count".
    def return_value(e)
      return "#{R}.list_ret" if e.nil?
      return "#{R}.list_ret(#{args(e[1])})" if e[0] == :list
      return "(#{cond(e[1])} ? #{return_value(e[2])} : #{return_value(e[3])})" if e[0] == :cond
      return "#{e[1]}.dup" if e[0] == :var && e[2] == :array
      return "#{R}.hash_list(#{e[1]})" if e[0] == :var && e[2] == :hash
      return "#{R}.list_of(#{call(e)})" if user_list_call?(e)
      return list(e) if listy?(e)
      expr(e)
    end

    def returns_list?(n)
      return false unless n.is_a?(Array)
      return false if n[0] == :anon_sub
      if n[0] == :return
        v = n[1]
        return v.nil? || v[0] == :list || (v[0] == :var && (v[2] == :array || v[2] == :hash)) || listy?(v)
      end
      n.any? { |c| returns_list?(c) }
    end

    def implicit_list?(block)
      last = block[1][-1]
      last && !NOT_VALUES.include?(last[0]) && listy?(last)
    end

    def user_sub_call?(e)
      e[0] == :call && @user_subs[e[1]]
    end

    def user_list_call?(e)
      user_sub_call?(e) && (@list_subs[e[1]] || @list_subs[Resolver.sub_name(e[1])])
    end

    def writes_var?(n, name)
      return false unless n.is_a?(Array)
      if n[0] == :assign || ((n[0] == :postfix || n[0] == :unop) && (n[1] == "++" || n[1] == "--"))
        t = n[2]
        return true if t.is_a?(Array) && t[0] == :var && t[1] == name
      end
      if n[0] == :bind
        t = n[2]
        return true if t.is_a?(Array) && t[0] == :var && t[1] == name
      end
      n.any? { |c| writes_var?(c, name) }
    end

    # ---- conditions (Ruby booleans) ------------------------------------

    def cond(e)
      case e[0]
      when :not then return "!(#{cond(e[1])})"
      when :and then return "(#{cond(e[1])} && #{cond(e[2])})"
      when :or then return "(#{cond(e[1])} || #{cond(e[2])})"
      when :binop
        c = comparison(e)
        return c if c
      when :var
        return "!#{e[1]}.empty?" if e[2] == :array || e[2] == :hash
      when :num
        return e[1] == 0 ? "false" : "true"
      when :bind
        return bind_cond(e)
      when :match
        return "#{R}.match?($ppism_topic, #{regex(e)})"
      when :assign
        return "(#{expr(e)} > 0)" if list_lhs?(e[2])
      end
      return "(#{expr(e)} != 0)" if int?(e)
      "#{R}.truthy?(#{expr(e)})"
    end

    def comparison(e)
      op = e[1]
      if (RELATIONAL.include?(op) || EQUALITY.include?(op)) && e[2][0] == :binop &&
         same_tier?(op, e[2][1])
        # 5.32 chained comparison: a < b < c is a < b && b < c, b once.
        t = temp
        inner = e[2]
        left = comparison([:binop, inner[1], inner[2], [:assign_temp, t, inner[3]], inner[4]])
        right = comparison([:binop, op, [:temp, t], e[3], e[4]])
        return "(#{left} && #{right})"
      end
      if NUM_CMP[op]
        return "#{scalar(e[2])} #{op} #{scalar(e[3])}" if int?(e[2]) && int?(e[3])
        return "#{R}.#{NUM_CMP_FN[op]}(#{scalar(e[2])}, #{scalar(e[3])})"
      end
      return "#{R}.#{STR_CMP_FN[op]}(#{expr(e[2])}, #{expr(e[3])})" if STR_CMP_FN[op]
      return "#{R}.isa?(#{expr(e[2])}, #{expr(e[3])})" if op == "isa"
      nil
    end

    def same_tier?(a, b)
      (RELATIONAL.include?(a) && RELATIONAL.include?(b)) || (EQUALITY.include?(a) && EQUALITY.include?(b))
    end

    # ---- expressions (Perl values) -------------------------------------

    def expr(e)
      case e[0]
      when :num then num_literal(e[1])
      when :str then ruby_string(e[1])
      when :interp then interp(e[1])
      when :var
        case e[2]
        when :array then "#{e[1]}.size"
        when :hash then "#{e[1]}.size"
        else e[1]
        end
      when :special then special(e)
      when :temp then e[1]
      when :assign_temp then "(#{e[1]} = #{expr(e[2])})"
      when :elem
        int?(e[2]) ? "#{e[1]}[#{expr(e[2])}]" : "#{R}.elem(#{e[1]}, #{expr(e[2])})"
      when :helem then "#{R}.hget(#{e[1]}, #{key(e[2])})"
      when :index then "#{R}.elem(#{R}.aref(#{expr(e[1])}), #{expr(e[2])})"
      when :hindex then "#{R}.hget(#{R}.href(#{expr(e[1])}), #{key(e[2])})"
      when :slice, :hslice, :lslice, :aslice_ref, :hslice_ref, :kvslice, :kvslice_index then "#{list(e)}.last"
      when :arylen then "(#{e[1]}.size - 1)"
      when :my, :mylist, :our, :state
        v = e[1][0]
        e[0] == :my || e[0] == :mylist ? "#{v[1]} = #{empty_value_of(v)}" : v[1]
      when :local then expr(e[1][0])
      when :assign
        # @a = LIST in scalar context is the number of elements on the right.
        lhs = [:my, :our, :local, :state].include?(e[2][0]) && e[2][1].size == 1 ? e[2][1][0] : e[2]
        if e[1] == "=" && lhs[0] == :var && lhs[2] != :scalar && !list_lhs?(e[2])
          t = temp
          return "(#{t} = #{list_copy(e[3])}; #{assign_op("=", lhs, [:temp_value, t])}; #{t}.size)"
        end
        assign(e)
      when :temp_value then e[1]
      when :binop then binop(e)
      when :unop then unop(e)
      when :postfix then postfix(e)
      when :not then "#{R}.bool_val(#{cond(e)})"
      when :and
        t = temp
        "(#{R}.truthy?(#{t} = #{expr(e[1])}) ? #{expr(e[2])} : #{t})"
      when :or
        t = temp
        "(#{R}.truthy?(#{t} = #{expr(e[1])}) ? #{t} : #{expr(e[2])})"
      when :or_d
        t = temp
        "((#{t} = #{expr(e[1])}).nil? ? #{expr(e[2])} : #{t})"
      when :cond then "(#{cond(e[1])} ? #{expr(e[2])} : #{expr(e[3])})"
      when :list then e[1].empty? ? "nil" : expr(e[1][-1])
      when :range then list(e)
      when :call
        user_list_call?(e) ? "#{R}.scalar_of(#{call(e)})" : call(e)
      when :method then "#{R}.scalar_of(#{method_call(e)})"
      when :call_ref then "#{R}.scalar_of(#{R}.call_code(#{expr(e[1])}#{e[2].empty? ? "" : ", " + args(e[2])}))"
      when :ref then make_ref(e[1])
      when :funcref then code_ref(e[1])
      when :anon_array then "#{R}::Ref.new(#{list([:list, e[1], e[-1]])})"
      when :anon_hash then "#{R}::Ref.new(#{R}.hash_from(#{list([:list, e[1], e[-1]])}))"
      when :anon_sub then anon_sub(e)
      when :deref then deref(e)
      when :do_block then "begin\n#{block_body(e[1], 1)}\nend"
      when :eval_block then "#{R}.eval_block {\n#{block_body(e[1], 1)}\n}"
      when :bind then bind(e)
      when :match then "#{R}.bool_val(#{R}.match?($ppism_topic, #{regex(e)}))"
      when :subst then bind([:bind, "=~", [:var, "$ppism_topic", :scalar, e[-1]], e, e[-1]])
      when :trans then bind([:bind, "=~", [:var, "$ppism_topic", :scalar, e[-1]], e, e[-1]])
      when :qr then "#{R}.qr(#{pattern(e[1])}, #{e[2].inspect})"
      when :readline then readline(e)
      when :package_name then ruby_string(e[1] || "main")
      when :isa_assign then "#{R}.set_isa(#{e[1].inspect}, #{list(e[2])})"
      when :fh then fh(e)
      else
        raise ParseError.new("cannot translate #{e[0]}", e[-1])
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
      case e[1]
      when "cap" then "#{R}.cap(#{e[2]})"
      when "prematch" then "#{R}.prematch"
      when "postmatch" then "#{R}.postmatch"
      when "named" then "#{R}.named_caps"
      else raise ParseError.new("cannot translate special #{e[1]}", e[-1])
      end
    end

    def binop(e)
      op = e[1]
      c = comparison(e)
      return "#{R}.bool_val(#{c})" if c
      a = e[2]
      b = e[3]
      if int?(e)
        return "#{paren(a)} #{op} #{paren(b)}"
      end
      case op
      when "x"
        return "#{R}.list_repeat(#{list(a)}, #{expr(b)}).last" if a[0] == :list
        "#{R}.repeat(#{expr(a)}, #{expr(b)})"
      when "<=>" then "#{R}.num_cmp(#{expr(a)}, #{expr(b)})"
      when "cmp" then "#{R}.str_cmp(#{expr(a)}, #{expr(b)})"
      when "xor", "^^" then "#{R}.bool_val(#{cond(a)} ^ #{cond(b)})"
      else "#{R}.#{ARITH_FN[op]}(#{expr(a)}, #{expr(b)})"
      end
    end

    def paren(e)
      s = expr(e)
      e[0] == :binop || e[0] == :unop ? "(#{s})" : s
    end

    def unop(e)
      case e[1]
      when "-"
        return "-#{paren(e[2])}" if int?(e[2])
        "#{R}.neg(#{expr(e[2])})"
      when "~" then "#{R}.bnot(#{expr(e[2])})"
      when "++", "--"
        sign = e[1] == "++" ? "+" : "-"
        return "(#{e[2][1]} #{sign}= 1)" if e[2][0] == :var && int?(e[2])
        "(#{incdec_stmt(e[1], e[2])})"
      else expr(e[2])
      end
    end

    def postfix(e)
      t = temp
      "(#{t} = #{expr(e[2])}; #{incdec_stmt(e[1], e[2])}; #{t})"
    end

    def list_lhs?(lhs)
      lhs[0] == :mylist || lhs[0] == :list || (lhs[0] == :local && lhs[1].size > 1) ||
        ((lhs[0] == :our || lhs[0] == :state) && lhs[1].size > 1)
    end

    def assign(e)
      op = e[1]
      lhs = e[2]
      rhs = e[3]
      if list_lhs?(lhs)
        # In an expression a list assignment counts the right-hand side.
        t = temp
        return "(#{t} = #{list(rhs)}; #{list_assign(lhs[1], [:temp_list, t])}; #{t}.size)"
      end
      if lhs[0] == :state
        v = lhs[1][0]
        return "(#{v[1]}_init ? #{v[1]} : (#{v[1]}_init = true; #{assign_op(op, v, rhs)}))"
      end
      lhs = lhs[1][0] if lhs[0] == :my || lhs[0] == :our || lhs[0] == :local
      assign_op(op, lhs, rhs)
    end

    # An array or hash among the targets takes the rest, like Ruby's splat.
    def list_assign(targets, rhs)
      src = rhs[0] == :temp_list ? rhs[1] : list(rhs)
      return src if targets.empty?
      simple = targets.all? { |v| v[0] == :var } && targets.count { |v| v[2] != :scalar } <= 1 &&
               (targets.none? { |v| v[2] != :scalar } || targets[-1][2] == :array)
      if simple
        names = targets.map { |v| v[2] == :array ? "*#{v[1]}" : v[1] }
        return "#{names[0]}, = #{src}" if names.size == 1 && !names[0].start_with?("*")
        return "#{names.join(", ")} = #{src}"
      end
      t = temp
      parts = ["#{t} = #{src}.dup"]
      targets.each do |v|
        if v[0] == :var && v[2] == :array
          parts << "#{v[1]} = #{t}.slice!(0, #{t}.size)"
        elsif v[0] == :var && v[2] == :hash
          parts << "#{v[1]} = #{R}.hash_from(#{t}.slice!(0, #{t}.size))"
        elsif v[0] == :call && v[1] == "undef"
          parts << "#{t}.shift"
        else
          parts << assign_to(v, "#{t}.shift")
        end
      end
      parts.join("; ")
    end

    def assign_op(op, lhs, rhs)
      if lhs[0] == :var && lhs[2] == :array
        return "#{lhs[1]} = #{list_copy(rhs)}" if op == "="
        return "#{lhs[1]} = #{R}.list_repeat(#{lhs[1]}, #{expr(rhs)})" if op == "x="
      end
      if lhs[0] == :var && lhs[2] == :hash && op == "="
        return "#{lhs[1]} = #{R}.hash_from(#{list(rhs)})"
      end
      if (lhs[0] == :slice || lhs[0] == :hslice) && op == "="
        return slice_assign(lhs, rhs)
      end
      if lhs[0] == :deref && op == "="
        return deref_assign(lhs, rhs)
      end
      if op == "="
        return assign_to(lhs, scalar_value(rhs))
      end
      base = op[0...-1]
      if lhs[0] == :var && int?([:binop, base, lhs, rhs])
        return "#{lhs[1]} #{op} #{expr(rhs)}"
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
      return "#{rhs[1]}.size" if rhs[0] == :var && (rhs[2] == :array || rhs[2] == :hash)
      return "#{list(rhs)}.size" if rhs[0] == :call && (rhs[1] == "grep" || rhs[1] == "map" || rhs[1] == "keys" || rhs[1] == "values")
      expr(rhs)
    end

    def assign_to(lhs, value)
      case lhs[0]
      when :var
        return "#{lhs[1]} = #{R}.list_of(#{value})" if lhs[2] == :array
        return "#{lhs[1]} = #{R}.hash_from(#{R}.list_of(#{value}))" if lhs[2] == :hash
        "#{lhs[1]} = #{value}"
      when :elem then "#{R}.set_elem(#{lhs[1]}, #{expr(lhs[2])}, #{value})"
      when :helem then "#{R}.hset(#{lhs[1]}, #{key(lhs[2])}, #{value})"
      when :index then "#{R}.set_elem(#{viv(lhs[1], :array)}, #{expr(lhs[2])}, #{value})"
      when :hindex then "#{R}.hset(#{viv(lhs[1], :hash)}, #{key(lhs[2])}, #{value})"
      when :my, :our, :local, :state then assign_to(lhs[1][0], value)
      when :deref
        return "#{R}.sref(#{expr(lhs[2])}).set(#{value})" if lhs[1] == "$"
        raise ParseError.new("cannot assign to #{lhs[1]}{}", lhs[-1])
      when :call
        if lhs[1] == "substr"
          a = lhs[2]
          len = a[2] ? expr(a[2]) : "nil"
          return assign_to(a[0], "#{R}.substr_replace(#{expr(a[0])}, #{expr(a[1])}, #{len}, #{value})")
        end
        raise ParseError.new("cannot assign to #{lhs[1]}()", lhs[-1])
      when :cond
        "(#{cond(lhs[1])} ? (#{assign_to(lhs[2], value)}) : (#{assign_to(lhs[3], value)}))"
      # (my $t = $s) =~ s/// works on $t after the copy.
      when :assign then assign_to(lhs[2], value)
      else raise ParseError.new("cannot assign to #{lhs[0]}", lhs[-1])
      end
    end

    def slice_assign(lhs, rhs)
      t = temp
      if lhs[0] == :slice
        "(#{t} = #{list(rhs)}; #{list(lhs[2])}.each_with_index { |_i, _n| #{R}.set_elem(#{lhs[1]}, _i, #{t}[_n]) })"
      else
        "(#{t} = #{list(rhs)}; #{list(lhs[2])}.each_with_index { |_k, _n| #{R}.hset(#{lhs[1]}, _k, #{t}[_n]) })"
      end
    end

    def deref_assign(lhs, rhs)
      case lhs[1]
      when "@" then "#{R}.replace_array(#{viv(lhs[2], :array)}, #{list(rhs)})"
      when "%" then "#{R}.replace_hash(#{viv(lhs[2], :hash)}, #{list(rhs)})"
      else assign_to(lhs, expr(rhs))
      end
    end

    # The Array or Hash a reference expression points to, creating it when
    # the expression is a place that still holds undef (autovivification).
    def viv(base, kind)
      fn = kind == :array ? "aref" : "href"
      if [:var, :elem, :helem, :index, :hindex].include?(base[0]) && !(base[0] == :var && base[2] != :scalar)
        "#{R}.#{fn}(#{assign_to(base, "#{R}.ensure_ref(#{expr(base)}, :#{kind})")})"
      else
        "#{R}.#{fn}(#{expr(base)})"
      end
    end

    def key(k)
      k[0] == :str ? ruby_string(k[1]) : "#{R}.key(#{expr(k)})"
    end

    # ---- references ------------------------------------------------------

    def make_ref(t)
      case t[0]
      when :var
        case t[2]
        when :array, :hash then "#{R}::Ref.new(#{t[1]})"
        else "#{R}::ScalarRef.new(lambda { #{t[1]} }, lambda { |_v| #{t[1]} = _v })"
        end
      when :deref
        t[1] == "@" ? "#{R}::Ref.new(#{viv(t[2], :array)})" : "#{R}::Ref.new(#{viv(t[2], :hash)})"
      when :funcref then code_ref(t[1])
      when :elem, :helem, :index, :hindex
        "#{R}::ScalarRef.new(lambda { #{expr(t)} }, lambda { |_v| #{assign_to(t, "_v")} })"
      when :list then "#{R}.list_ret(#{t[1].map { |x| make_ref(x) }.join(", ")})"
      when :anon_sub then expr(t)
      else "#{R}::ScalarRef.new(lambda { #{expr(t)} }, nil)"
      end
    end

    def code_ref(name)
      return "#{R}.sub_ref(#{name.inspect})" if name.include?("::")
      "lambda { |*_a| #{Resolver.sub_name(name)}(*_a) }"
    end

    # The lambda is stored in a variable first so __SUB__ inside can name it.
    def anon_sub(e)
      was = @in_sub
      loops = @loops
      @in_sub = true
      @loops = []
      me = temp
      (@self_subs ||= []).push(me)
      body = block_body(with_implicit_return(e[1]), 1)
      @self_subs.pop
      @in_sub = was
      @loops = loops
      "(#{me} = nil; #{me} = lambda { |*_args|\n#{body}\n})"
    end

    def deref(e)
      inner = expr(e[2])
      case e[1]
      when "@" then "#{R}.aref(#{inner}).size"
      when "%" then "#{R}.href(#{inner}).size"
      when "$#" then "(#{R}.aref(#{inner}).size - 1)"
      else "#{R}.sref(#{inner}).get"
      end
    end

    def method_call(e)
      a = e[3].empty? ? "" : ", " + args(e[3])
      code = "#{R}.call_method(#{expr(e[1])}, #{e[2].inspect}#{a})"
      alias_call?(e) ? aliased(e, code) : code
    end

    # ---- regular expressions --------------------------------------------

    def pattern(p)
      return ruby_string(p[1]) if p[0] == :str
      return "#{R}.pattern_str(#{expr(p)})" unless p[0] == :interp
      body = ""
      p[1].each do |part|
        body += if part[0] == :str
                  escape(part[1])
                else
                  "\#{#{R}.pattern_str(#{expr(part)})}"
                end
      end
      "\"#{body}\""
    end

    def regex(m)
      "#{R}.re(#{pattern(m[1])}, #{m[2].inspect})"
    end

    def bind_cond(e)
      r = e[3]
      c = case r[0]
          when :match then "#{R}.match#{r[2].include?("g") ? "_g" : ""}?(#{expr(e[2])}, #{regex(r)})"
          when :subst, :trans then "#{R}.truthy?(#{bind([:bind, "=~", e[2], r, e[-1]])})"
          else "#{R}.match?(#{expr(e[2])}, #{R}.re(#{R}.pattern_str(#{expr(r)}), \"\"))"
          end
      e[1] == "!~" ? "!#{c}" : c
    end

    def bind(e)
      target = e[2]
      r = e[3]
      case r[0]
      when :subst
        flags = r[3]
        repl = r[2][0] == :code ? expr(r[2][1]) : expr(r[2])
        call = "#{R}.subst(#{expr(target)}, #{regex([:match, r[1], flags])}, #{flags.include?("g")}) { #{repl} }"
        return call + "[0]" if flags.include?("r")
        t = temp
        return "(#{t} = #{call}; #{assign_to(target, "#{t}[0]")}; #{t}[1])" if lvalue?(target)
        "#{call}[1]"
      when :trans
        t = temp
        call = "#{R}.tr(#{expr(target)}, #{r[1].inspect}, #{r[2].inspect}, #{r[3].inspect})"
        return "#{call}[0]" if r[3].include?("r")
        return "(#{t} = #{call}; #{assign_to(target, "#{t}[0]")}; #{t}[1])" if lvalue?(target)
        "#{call}[1]"
      else
        "#{R}.bool_val(#{bind_cond(e)})"
      end
    end

    def lvalue?(t)
      [:var, :elem, :helem, :index, :hindex, :my, :our, :local].include?(t[0]) ||
        (t[0] == :assign)
    end

    # m//g in scalar context walks the string; in list context every match.
    def match_list(target, m)
      "#{R}.match_list(#{target}, #{regex(m)}, #{m[2].include?("g")})"
    end

    def readline(e)
      src = e[1].is_a?(String) ? ruby_string(e[1]) : expr(e[1])
      "#{R}.readline(#{src})"
    end

    def fh(e)
      e[1].is_a?(String) ? ruby_string(e[1]) : expr(e[1])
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

  # Pass 1: Perl names -> Ruby names. Rewrites [:sv]/[:av]/[:hv]/[:elem]/
  # [:helem]/[:slice]/[:hslice]/[:arylen] into [:var, ruby_name, :scalar|
  # :array|:hash, line] and the subscript nodes with Ruby container names.
  # Punctuation variables become Ruby globals ($ppism_...) or [:special].
  # Subs of a package get their full name; calls are qualified to match.
  class Resolver
    SPECIAL_GLOBALS = { "@" => "$ppism_eval_error", "!" => "$ppism_errno", "," => "$ppism_ofs",
                        "\"" => "$ppism_listsep", "/" => "$ppism_irs", "\\" => "$ppism_ors",
                        ";" => "$ppism_subsep", "0" => "$ppism_program", "." => "$ppism_lineno",
                        "_" => "$ppism_topic" }

    def initialize(tree)
      @tree = tree
    end

    def self.base_name(sigil, name)
      base = name.split("::").join("__")
      base = "v_#{base}" if base[0] >= "A" && base[0] <= "Z"
      base = "#{base}_ary" if sigil == "@"
      base = "#{base}_h" if sigil == "%"
      base += "_" if Emitter::RUBY_RESERVED.include?(base)
      base
    end

    def self.sub_name(name)
      n = name
      n = "v_#{n}" if n[0] >= "A" && n[0] <= "Z"
      n += "_" if Emitter::RUBY_RESERVED.include?(n) || Emitter::RUBY_TAKEN_METHODS.include?(n)
      n
    end

    def resolve
      @globals = {}
      @fallback = {}
      @declared_globals = {}
      @package = "main"
      @user_subs = {}
      collect_subs(@tree[1])
      @tree[1].each { |s| collect_sub_free(s) if s[0] == :sub }
      @scopes = [{}]
      @in_sub = false
      @package = "main"
      block = [:block, statements(@tree[1]), @tree[2]]
      @undeclared = {}
      @fallback.each_key { |k| @undeclared[k] = true unless @declared_globals[k] }
      block
    end

    # Ruby names of variables used without any `my` (no strict).
    def undeclared
      @undeclared
    end

    # Name a call uses -> true (a main sub, a Ruby method) or the full
    # name of a package sub ("Foo::bar", run through Runtime.call_sub).
    def user_subs
      @user_subs
    end

    private

    def collect_subs(stmts, package = "main")
      stmts.each do |s|
        case s[0]
        when :package then package = s[1]
        when :package_block then collect_subs(s[2][1], s[1])
        when :sub
          full = s[1].include?("::") ? s[1] : (package == "main" ? nil : "#{package}::#{s[1]}")
          if full
            @user_subs[full] = full
          else
            @user_subs[s[1]] = true
          end
        end
      end
    end

    # ---- which file-scope variables do subs use? -----------------------

    def collect_sub_free(sub)
      declared = {}
      used = {}
      walk_vars(sub[2], declared, used)
      used.each_key { |k| @globals[k] = true unless declared[k] }
    end

    def walk_vars(n, declared, used)
      return unless n.is_a?(Array)
      case n[0]
      when :my, :mylist, :state
        n[1].each { |v| declared[key_of(v)] = true }
        return
      when :sv then used["$" + n[1]] = true unless n[1] == "_"
      when :av then used["@" + n[1]] = true unless n[1] == "_"
      when :hv then used["%" + n[1]] = true
      when :elem, :arylen, :slice then used["@" + n[1]] = true unless n[1] == "_"
      when :helem, :hslice, :kvslice then used["%" + n[1]] = true
      when :kvslice_index then used["@" + n[1]] = true
      end
      n.each { |c| walk_vars(c, declared, used) }
    end

    def key_of(v)
      case v[0]
      when :av then "@" + v[1]
      when :hv then "%" + v[1]
      else "$" + v[1]
      end
    end

    # ---- scopes ----------------------------------------------------------

    def declare(key)
      sigil = key[0]
      base = Resolver.base_name(sigil, key[1..-1])
      name = if !@in_sub && @scopes.size == 1 && @globals[key]
               @declared_globals["$#{base}"] = true
               "$#{base}"
             elsif visible?(key)
               unique(base)
             else
               base
             end
      @scopes[-1][key] = name
      name
    end

    def declare_global(key, prefix = "")
      base = Resolver.base_name(key[0], key[1..-1])
      name = "$#{prefix}#{base}"
      @declared_globals[name] = true
      @scopes[-1][key] = name
      name
    end

    def visible?(key)
      @scopes.any? { |s| s[key] }
    end

    def unique(base)
      i = 2
      i += 1 while @scopes.any? { |s| s.values.include?("#{base}_#{i}") }
      "#{base}_#{i}"
    end

    def lookup(key)
      @scopes.reverse_each { |s| return s[key] if s[key] }
      return(@in_sub ? "_args" : "ARGV") if key == "@_"
      base = Resolver.base_name(key[0], key[1..-1])
      # Undeclared (no strict) or a file-scope variable seen from a sub.
      @fallback["$#{base}"] = true
      "$#{base}"
    end

    def lexical?(key)
      @scopes.reverse_each { |s| return !s[key].start_with?("$") if s[key] }
      false
    end

    def with_scope
      @scopes.push({})
      integer = @integer
      result = yield
      @integer = integer
      @scopes.pop
      result
    end

    INTEGER_OPS = ["+", "-", "*", "/", "%"]

    # ---- rewriting -----------------------------------------------------

    # A pragma only changes how the rest of its block is rewritten, so it
    # leaves no statement behind.
    def statements(stmts)
      out = []
      stmts.each do |s|
        if s[0] == :pragma
          @integer = s[2]
        else
          out << node(s)
        end
      end
      out
    end

    def scalar_node(name, l)
      return [:special, "cap", name.to_i, l] if digits?(name)
      return [:special, "cap", 0, l] if name == "&"
      return [:special, "prematch", l] if name == "`"
      return [:special, "postmatch", l] if name == "'"
      return [:var, SPECIAL_GLOBALS[name], :scalar, l] if SPECIAL_GLOBALS[name] && !@scopes.any? { |s| s["$" + name] }
      [:var, lookup("$" + name), :scalar, l]
    end

    def digits?(s)
      return false if s.empty?
      s.each_char { |c| return false unless c >= "0" && c <= "9" }
      s != "0"
    end

    def hash_name(name)
      return "#{Emitter::R}.named_caps" if name == "+"
      return "ENV" if name == "ENV"
      lookup("%" + name)
    end

    def node(n)
      return n unless n.is_a?(Array)
      case n[0]
      when :sv then scalar_node(n[1], n[2])
      when :av then [:var, lookup("@" + n[1]), :array, n[2]]
      when :hv then [:var, hash_name(n[1]), :hash, n[2]]
      when :elem then [:elem, lookup("@" + n[1]), node(n[2]), n[3]]
      when :helem then [:helem, hash_name(n[1]), node(n[2]), n[3]]
      when :slice then [:slice, lookup("@" + n[1]), node(n[2]), n[3]]
      when :hslice then [:hslice, hash_name(n[1]), node(n[2]), n[3]]
      when :kvslice then [:kvslice, hash_name(n[1]), node(n[2]), n[3]]
      when :kvslice_index then [:kvslice_index, lookup("@" + n[1]), node(n[2]), n[3]]
      when :arylen then [:arylen, lookup("@" + n[1]), n[2]]
      when :my, :mylist
        # The initializer of `my $x = $x` sees the outer $x; assign handles
        # that order. Here the names are declared.
        [n[0], n[1].map { |v| [:var, declare(key_of(v)), var_kind(v), v[2]] }, n[2]]
      when :our
        [:our, n[1].map { |v| [:var, declare_global(key_of(v)), var_kind(v), v[2]] }, n[2]]
      when :state
        prefix = "state_#{@sub_name || "main"}_"
        [:state, n[1].map { |v| [:var, declare_global(key_of(v), prefix), var_kind(v), v[2]] }, n[2]]
      when :assign
        rhs = node(n[3])
        lhs = n[2]
        isa = lhs[0] == :our && lhs[1].size == 1 ? lhs[1][0] : lhs
        if isa[0] == :av && isa[1] == "ISA"
          return [:isa_assign, @package, rhs, n[4]]
        end
        op = @integer && INTEGER_OPS.include?(n[1][0...-1]) ? "i#{n[1]}" : n[1]
        [:assign, op, node(lhs), rhs, n[4]]
      when :block then [:block, with_scope { statements(n[1]) }, n[2]]
      when :binop
        op = @integer && INTEGER_OPS.include?(n[1]) ? "i#{n[1]}" : n[1]
        [:binop, op, node(n[2]), node(n[3]), n[4]]
      when :package
        @package = n[1]
        n
      when :package_block
        saved = @package
        @package = n[1]
        body = node(n[2])
        @package = saved
        [:package_block, n[1], body, n[3]]
      when :package_name then [:package_name, @package, n[-1]]
      when :class then resolve_class(n)
      when :use_parent then [:isa_assign, @package, [:list, n[1].map { |x| [:str, x, n[2]] }, n[2]], n[2]]
      when :sub
        was = @in_sub
        saved_name = @sub_name
        @in_sub = true
        @sub_name = n[1].split("::").join("__")
        saved = @scopes
        @scopes = [{}]
        body = node(n[2])
        @scopes = saved
        @in_sub = was
        @sub_name = saved_name
        name = n[1].include?("::") || @package == "main" ? n[1] : "#{@package}::#{n[1]}"
        [:sub, name.include?("::") ? name : Resolver.sub_name(name), body, n[3]]
      when :anon_sub
        was = @in_sub
        @in_sub = true
        body = node(n[1])
        @in_sub = was
        [:anon_sub, body, n[2]]
      when :call
        name = n[1]
        qualified = @package == "main" || name.include?("::") ? name : "#{@package}::#{name}"
        name = qualified if @user_subs[qualified].is_a?(String) && !Emitter::BUILTINS.include?(name)
        args = node(n[2])
        args += [[:str, @package, n[3]]] if name == "bless" && args.size == 1
        [:call, name, args, n[3]]
      when :foreach
        list = node(n[2])
        with_scope do
          # Without my, the loop runs on the global (localized) unless a
          # lexical of that name is in scope. A file-scope lexical that subs
          # share is a Ruby global too; localizing it gives the same result.
          var = if n[1][0] == :my || n[1][0] == :mylist
                  node(n[1])
                elsif n[1][0] == :our
                  v = n[1][1][0]
                  [:var, declare_global(key_of(v)), :scalar, v[2]]
                elsif n[1][1] == "_"
                  [:var, "$ppism_topic", :scalar, n[1][2]]
                elsif lexical?("$" + n[1][1])
                  [:var, declare("$" + n[1][1]), :scalar, n[1][2]]
                else
                  [:var, lookup("$" + n[1][1]), :scalar, n[1][2]]
                end
          [:foreach, var, list, node(n[3]), n[4]]
        end
      when :cfor
        with_scope { [:cfor, node(n[1]), node(n[2]), node(n[3]), node(n[4]), n[5]] }
      when :if
        [:if, n[1].map { |c| [node(c[0]), node(c[1])] }, node(n[2]), n[3]]
      when :try
        body = node(n[1])
        rest = with_scope do
          var = [:var, declare("$" + n[2][1]), :scalar, n[2][2]]
          [var, node(n[3])]
        end
        n.size == 6 ? [:try, body, rest[0], rest[1], node(n[4]), n[5]] : [:try, body, rest[0], rest[1], n[4]]
      else
        n.map { |c| node(c) }
      end
    end

    # [:class, name, fields, members, line]; each field is
    # [ruby_local, name, kind, attrs, default].
    def resolve_class(n)
      saved = @package
      @package = n[1]
      stmts = n[2][1]
      field_nodes = stmts.select { |s| s[0] == :field }
      keys = field_nodes.map { |f| key_of(f[1]) }
      members = []
      fields = nil
      in_class_scope(keys) do |names|
        fields = field_nodes.each_with_index.map do |f, i|
          [names[i], f[1][1], var_kind(f[1]), f[2], f[3] ? node(f[3]) : nil]
        end
        stmts.each do |s|
          case s[0]
          when :field then nil
          when :adjust then members << [:adjust, node(s[1]), s[2]]
          end
        end
      end
      stmts.each do |s|
        next unless s[0] == :method_def
        in_class_scope(keys) do |_names|
          members << [:method_def, s[1], node(s[2]), s[3]]
        end
      end
      stmts.each { |s| members << node(s) unless [:field, :adjust, :method_def].include?(s[0]) }
      @package = saved
      [:class, n[1], fields, members, n[3]]
    end

    def in_class_scope(keys)
      was = @in_sub
      saved = @scopes
      @in_sub = true
      @scopes = [{ "$self" => "_self" }]
      names = keys.map { |k| declare(k) }
      result = yield names
      @scopes = saved
      @in_sub = was
      result
    end

    def var_kind(v)
      case v[0]
      when :av then :array
      when :hv then :hash
      else :scalar
      end
    end
  end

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

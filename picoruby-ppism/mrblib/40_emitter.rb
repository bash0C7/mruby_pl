module Ppism
  # Perl tree -> Ruby source, in three passes:
  #   1. resolve: give every Perl variable its Ruby name (locals, globals for
  #      file-scope variables a sub uses, x_2 for an inner my that hides x)
  #   2. infer:   find the variables that only ever hold integers
  #   3. emit:    write Ruby, plain where integers are proven and through
  #               Ppism::Runtime where Perl's semantics differ from Ruby's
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
                          "binding", "caller", "fork", "test", "select", "sub"]
    INT_BINOPS = ["+", "-", "%"]
    BUILTINS = ["print", "say", "printf", "sprintf", "join", "push", "unshift", "pop", "shift",
                "scalar", "reverse", "sort", "length", "lc", "uc", "int", "abs", "defined",
                "die", "undef"]
    NUM_CMP = { "==" => "==", "!=" => "!=", "<" => "<", ">" => ">", "<=" => "<=", ">=" => ">=" }
    NUM_CMP_FN = { "==" => "num_eq", "!=" => "num_ne", "<" => "num_lt", ">" => "num_gt",
                   "<=" => "num_le", ">=" => "num_ge" }
    STR_CMP_FN = { "eq" => "str_eq", "ne" => "str_ne", "lt" => "str_lt", "gt" => "str_gt",
                   "le" => "str_le", "ge" => "str_ge" }
    ARITH_FN = { "+" => "add", "-" => "sub", "*" => "mul", "/" => "div", "%" => "mod", "**" => "pow" }

    def initialize(tree)
      @tree = tree
    end

    def emit
      resolver = Resolver.new(@tree)
      resolved = resolver.resolve
      @ints = IntInference.new(resolved, resolver.undeclared).int_vars
      @list_subs = {}
      resolved[1].each { |s| @list_subs[s[1]] = true if s[0] == :sub && returns_list?(s[2]) }
      # Without strict, Perl makes a variable on first use. Each run starts
      # them afresh: Ruby globals would otherwise carry over between runs.
      @preamble = resolver.undeclared.keys.map { |k| k.end_with?("_ary") ? "#{k} = []" : "#{k} = nil" }.join("; ")
      @out = ""
      @line = 1
      @temp = 0
      @loops = []
      @in_sub = false
      subs = resolved[1].select { |s| s[0] == :sub }
      rest = resolved[1].reject { |s| s[0] == :sub }
      # Perl defines every sub before the program runs; Ruby defines a method
      # when execution reaches `def`, so the subs go first.
      subs.each { |s| emit_stmt(s, 0) }
      rest.each { |s| emit_stmt(s, 0) }
      @out += "\n" unless @out.end_with?("\n")
      @out
    end

    private

    # ---- output helpers --------------------------------------------------

    def put_line(depth, code, src_line = nil)
      if src_line
        while @line < src_line
          @out += "\n"
          @line += 1
        end
      end
      unless @preamble.empty?
        code = "#{@preamble}; #{code}"
        @preamble = ""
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

    # ---- statements ------------------------------------------------------

    def emit_block(block, depth)
      block[1].each { |s| emit_stmt(s, depth) }
    end

    def emit_stmt(s, d)
      l = s[-1]
      case s[0]
      when :sub
        put_line(d, "def #{s[1]}(*_args)", l)
        was = @in_sub
        @in_sub = true
        emit_block(s[2], d + 1)
        @in_sub = was
        put_line(d, "end")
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
        put_line(d, "while #{cond(s[1])}", l)
        @loops.push([:plain])
        emit_block(s[2], d + 1)
        @loops.pop
        put_line(d, "end")
      when :cfor
        put_line(d, stmt_expr(s[1]), l) if s[1]
        put_line(d, "while #{s[2] ? cond(s[2]) : "true"}", s[1] ? nil : l)
        step = s[3] ? stmt_expr(s[3]) : nil
        @loops.push(step ? [:step, step] : [:plain])
        emit_block(s[4], d + 1)
        @loops.pop
        put_line(d + 1, step) if step
        put_line(d, "end")
      when :foreach
        var = s[1][0] == :my ? s[1][1][0] : s[1]
        if s[2][0] == :var && s[2][2] == :array && writes_var?(s[3], var[1])
          # Perl aliases the loop variable to each element; map! writes the
          # value back, so the body ends with the variable and next passes it.
          put_line(d, "#{s[2][1]}.map! do |#{var[1]}|", l)
          @loops.push([:alias, var[1]])
          emit_block(s[3], d + 1)
          put_line(d + 1, var[1])
        else
          put_line(d, "#{list(s[2])}.each do |#{var[1]}|", l)
          @loops.push([:plain])
          emit_block(s[3], d + 1)
        end
        @loops.pop
        put_line(d, "end")
      when :return
        put_line(d, "return #{return_value(s[1])}", l)
      when :last
        put_line(d, "break", l)
      when :next
        loop = @loops[-1] || [:plain]
        code = case loop[0]
               when :step then "#{loop[1]}; next"
               when :alias then "next #{loop[1]}"
               else "next"
               end
        put_line(d, code, l)
      else
        put_line(d, stmt_expr(s), l)
      end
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
        return e[1].map { |v| "#{v[1]} = #{v[2] == :array ? "[]" : "nil"}" }.join("; ")
      end
      expr(e)
    end

    def incdec_stmt(op, target)
      sign = op == "++" ? "+" : "-"
      if target[0] == :var && int?(target)
        "#{target[1]} #{sign}= 1"
      else
        assign_to(target, "#{R}.#{sign == "+" ? "add" : "sub"}(#{expr(target)}, 1)")
      end
    end

    # return (a, b) gives a ListValue and return @x a copy of the Array, so a
    # call in scalar context can tell "last element" from "count".
    def return_value(e)
      return "#{R}.list_ret" if e.nil?
      return "#{R}.list_ret(#{args(e[1])})" if e[0] == :list
      return "#{e[1]}.dup" if e[0] == :var && e[2] == :array
      return "#{R}.list_of(#{call(e)})" if user_list_call?(e)
      expr(e)
    end

    def returns_list?(n)
      return false unless n.is_a?(Array)
      if n[0] == :return
        v = n[1]
        return v.nil? || v[0] == :list || (v[0] == :var && v[2] == :array)
      end
      n.any? { |c| returns_list?(c) }
    end

    def user_sub_call?(e)
      e[0] == :call && !BUILTINS.include?(e[1])
    end

    def user_list_call?(e)
      user_sub_call?(e) && @list_subs[Resolver.sub_name(e[1])]
    end

    def writes_var?(n, name)
      return false unless n.is_a?(Array)
      if n[0] == :assign || ((n[0] == :postfix || n[0] == :unop) && (n[1] == "++" || n[1] == "--"))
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
        return "!#{e[1]}.empty?" if e[2] == :array
      when :num
        return e[1] == 0 ? "false" : "true"
      end
      return "(#{expr(e)} != 0)" if int?(e)
      "#{R}.truthy?(#{expr(e)})"
    end

    def comparison(e)
      op = e[1]
      if NUM_CMP[op]
        return "#{scalar(e[2])} #{op} #{scalar(e[3])}" if int?(e[2]) && int?(e[3])
        return "#{R}.#{NUM_CMP_FN[op]}(#{scalar(e[2])}, #{scalar(e[3])})"
      end
      return "#{R}.#{STR_CMP_FN[op]}(#{expr(e[2])}, #{expr(e[3])})" if STR_CMP_FN[op]
      nil
    end

    # ---- expressions (Perl values) -------------------------------------

    def expr(e)
      case e[0]
      when :num then e[1].to_s
      when :str then ruby_string(e[1])
      when :interp then interp(e[1])
      when :var then e[2] == :array ? "#{e[1]}.size" : e[1]
      when :elem
        int?(e[2]) ? "#{e[1]}[#{expr(e[2])}]" : "#{R}.elem(#{e[1]}, #{expr(e[2])})"
      when :arylen then "(#{e[1]}.size - 1)"
      when :my, :mylist
        v = e[1][0]
        v[2] == :array ? "#{v[1]} = []" : "#{v[1]} = nil"
      when :assign then assign(e)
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
      when :cond then "(#{cond(e[1])} ? #{expr(e[2])} : #{expr(e[3])})"
      when :list then e[1].empty? ? "nil" : expr(e[1][-1])
      when :range then list(e)
      when :call then user_list_call?(e) ? "#{R}.scalar_of(#{call(e)})" : call(e)
      else
        raise ParseError.new("cannot translate #{e[0]}", e[-1])
      end
    end

    # The value in a numeric context: an array counts its elements.
    def scalar(e)
      expr(e)
    end

    def binop(e)
      op = e[1]
      c = comparison(e)
      return "#{R}.bool_val(#{c})" if c
      a = e[2]
      b = e[3]
      if INT_BINOPS.include?(op) && int?(a) && int?(b)
        return "#{paren(a)} #{op} #{paren(b)}"
      end
      case op
      when "." then "#{R}.concat(#{expr(a)}, #{expr(b)})"
      when "x" then "#{R}.repeat(#{expr(a)}, #{expr(b)})"
      when "<=>" then "#{R}.num_cmp(#{expr(a)}, #{expr(b)})"
      when "cmp" then "#{R}.str_cmp(#{expr(a)}, #{expr(b)})"
      when "xor" then "#{R}.bool_val(#{cond(a)} ^ #{cond(b)})"
      else "#{R}.#{ARITH_FN[op]}(#{expr(a)}, #{expr(b)})"
      end
    end

    def paren(e)
      s = expr(e)
      e[0] == :binop || e[0] == :unop ? "(#{s})" : s
    end

    def unop(e)
      case e[1]
      when "-" then int?(e[2]) ? "-#{paren(e[2])}" : "#{R}.neg(#{expr(e[2])})"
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

    def assign(e)
      op = e[1]
      lhs = e[2]
      rhs = e[3]
      if lhs[0] == :mylist || lhs[0] == :list
        # An array in the list takes the rest, like Ruby's splat.
        names = lhs[1].map { |v| v[0] == :var && v[2] == :array ? "*#{v[1]}" : v[1] }
        return "#{names[0]}, = #{list(rhs)}" if names.size == 1 && !names[0].start_with?("*")
        return "#{names.join(", ")} = #{list(rhs)}"
      end
      lhs = lhs[1][0] if lhs[0] == :my
      assign_op(op, lhs, rhs)
    end


    def assign_op(op, lhs, rhs)
      if lhs[0] == :var && lhs[2] == :array
        return "#{lhs[1]} = #{list_copy(rhs)}" if op == "="
      end
      if op == "="
        value = rhs[0] == :var && rhs[2] == :array ? "#{rhs[1]}.size" : expr(rhs)
        return assign_to(lhs, value)
      end
      base = op[0...-1]
      if lhs[0] == :var && INT_BINOPS.include?(base) && int?(lhs) && int?(rhs)
        return "#{lhs[1]} #{op} #{expr(rhs)}"
      end
      current = expr(lhs)
      value = case base
              when "." then "#{R}.concat(#{current}, #{expr(rhs)})"
              when "||" then "(#{R}.truthy?(#{current}) ? #{current} : #{expr(rhs)})"
              when "&&" then "(#{R}.truthy?(#{current}) ? #{expr(rhs)} : #{current})"
              else "#{R}.#{ARITH_FN[base]}(#{current}, #{expr(rhs)})"
              end
      assign_to(lhs, value)
    end

    def assign_to(lhs, value)
      case lhs[0]
      when :var then "#{lhs[1]} = #{value}"
      when :elem then "#{R}.set_elem(#{lhs[1]}, #{expr(lhs[2])}, #{value})"
      else raise ParseError.new("cannot assign to #{lhs[0]}", lhs[-1])
      end
    end

    # ---- lists -----------------------------------------------------------

    # A Ruby Array holding the Perl list the node stands for.
    def list(e)
      case e[0]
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
        e[2] == :array ? e[1] : "[#{e[1]}]"
      when :call
        return call(e) if LIST_CALLS.include?(e[1])
        return "#{R}.list_of(#{call(e)})" if user_list_call?(e)
        "[#{call(e)}]"
      else
        "[#{expr(e)}]"
      end
    end

    LIST_CALLS = ["reverse", "sort"]

    def listy?(e)
      (e[0] == :var && e[2] == :array) || e[0] == :list || e[0] == :range ||
        (e[0] == :call && LIST_CALLS.include?(e[1])) || user_list_call?(e)
    end

    # Perl copies on @b = @a; a bare Ruby assignment would share the Array.
    def list_copy(e)
      s = list(e)
      inner = e[0] == :list && e[1].size == 1 ? e[1][0] : e
      inner[0] == :var && inner[2] == :array ? "#{s}.dup" : s
    end

    # Arguments spread into a Ruby call: arrays and ranges are splatted.
    def args(items)
      items.map { |i| listy?(i) ? "*#{list(i)}" : expr(i) }.join(", ")
    end

    def call(e)
      name = e[1]
      a = e[2]
      case name
      when "print" then "#{R}.print(#{args(a)})"
      when "say" then "#{R}.say(#{args(a)})"
      when "printf" then "#{R}.printf(#{args(a)})"
      when "sprintf" then "#{R}.sprintf(#{args(a)})"
      when "undef"
        return "nil" if a.empty?
        a[0][0] == :var && a[0][2] == :array ? "#{a[0][1]} = []" : assign_to(a[0], "nil")
      when "join" then "#{R}.join(#{args(a)})"
      when "push" then "#{a[0][1]}.push(#{args(a[1..-1])})"
      when "unshift" then "#{a[0][1]}.unshift(#{args(a[1..-1])})"
      when "pop" then "#{array_arg(a)}.pop"
      when "shift" then "#{array_arg(a)}.shift"
      when "scalar" then a[0][0] == :var && a[0][2] == :array ? "#{a[0][1]}.size" : expr(a[0])
      when "reverse" then "#{list([:list, a, e[-1]])}.reverse"
      when "sort" then "#{R}.sort(#{list([:list, a, e[-1]])})"
      when "length" then "#{R}.str(#{expr(a[0])}).size"
      when "lc" then "#{R}.str(#{expr(a[0])}).downcase"
      when "uc" then "#{R}.str(#{expr(a[0])}).upcase"
      when "int" then "#{R}.num(#{expr(a[0])}).to_i"
      when "abs" then "#{R}.num(#{expr(a[0])}).abs"
      when "defined" then "#{R}.bool_val(!(#{expr(a[0])}).nil?)"
      when "die" then "raise(#{R}.join(\"\", #{args(a)}))"
      else "#{Resolver.sub_name(name)}(#{args(a)})"
      end
    end

    def array_arg(a)
      return a[0][1] unless a.empty?
      @in_sub ? "_args" : "ARGV"
    end

    # ---- strings ---------------------------------------------------------

    def interp(parts)
      body = ""
      parts.each do |p|
        if p[0] == :str
          body += escape(p[1])
        elsif p[0] == :var && p[2] == :array
          body += "\#{#{R}.interp_array(#{p[1]})}"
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
               else c
               end
      end
      out
    end

    def int?(e)
      IntInference.int_expr?(e, @ints)
    end
  end

  # Pass 1: Perl names -> Ruby names. Rewrites [:sv]/[:av]/[:elem]/[:arylen]
  # into [:var, ruby_name, :scalar|:array, line], [:elem, ruby_array, idx, line]
  # and [:arylen, ruby_array, line].
  class Resolver
    def initialize(tree)
      @tree = tree
    end

    def self.base_name(sigil, name)
      base = name
      base = "v_#{base}" if base[0] >= "A" && base[0] <= "Z"
      base = "#{base}_ary" if sigil == "@"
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
      @tree[1].each { |s| collect_sub_free(s) if s[0] == :sub }
      @scopes = [{}]
      @in_sub = false
      block = [:block, @tree[1].map { |s| node(s) }, @tree[2]]
      @undeclared = {}
      @fallback.each_key { |k| @undeclared[k] = true unless @declared_globals[k] }
      block
    end

    # Ruby names of variables used without any `my` (no strict).
    def undeclared
      @undeclared
    end

    private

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
      when :my, :mylist
        n[1].each { |v| declared[key_of(v)] = true }
        return
      when :sv then used["$" + n[1]] = true unless n[1] == "_"
      when :av then used["@" + n[1]] = true unless n[1] == "_"
      when :elem, :arylen then used["@" + n[1]] = true unless n[1] == "_"
      end
      n.each { |c| walk_vars(c, declared, used) }
    end

    def key_of(v)
      (v[0] == :av ? "@" : "$") + v[1]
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
      return "_topic" if key == "$_"
      base = Resolver.base_name(key[0], key[1..-1])
      # Undeclared (no strict) or a file-scope variable seen from a sub.
      @fallback["$#{base}"] = true
      "$#{base}"
    end

    def with_scope
      @scopes.push({})
      result = yield
      @scopes.pop
      result
    end

    # ---- rewriting -----------------------------------------------------

    def node(n)
      return n unless n.is_a?(Array)
      case n[0]
      when :sv then [:var, lookup("$" + n[1]), :scalar, n[2]]
      when :av then [:var, lookup("@" + n[1]), :array, n[2]]
      when :elem then [:elem, lookup("@" + n[1]), node(n[2]), n[3]]
      when :arylen then [:arylen, lookup("@" + n[1]), n[2]]
      when :my, :mylist
        # The initializer of `my $x = $x` sees the outer $x; assign handles
        # that order. Here the names are declared.
        [n[0], n[1].map { |v| [:var, declare(key_of(v)), v[0] == :av ? :array : :scalar, v[2]] }, n[2]]
      when :assign
        rhs = node(n[3])
        [:assign, n[1], node(n[2]), rhs, n[4]]
      when :block then [:block, with_scope { n[1].map { |s| node(s) } }, n[2]]
      when :sub
        was = @in_sub
        @in_sub = true
        saved = @scopes
        @scopes = [{}]
        body = node(n[2])
        @scopes = saved
        @in_sub = was
        [:sub, Resolver.sub_name(n[1]), body, n[3]]
      when :foreach
        list = node(n[2])
        with_scope do
          var = if n[1][0] == :my
                  node(n[1])
                elsif n[1][1] == "_"
                  @scopes[-1]["$_"] = "_topic"
                  [:var, "_topic", :scalar, n[1][2]]
                else
                  [:var, declare("$" + n[1][1]), :scalar, n[1][2]]
                end
          [:foreach, var, list, node(n[3]), n[4]]
        end
      when :cfor
        with_scope { [:cfor, node(n[1]), node(n[2]), node(n[3]), node(n[4]), n[5]] }
      when :if
        [:if, n[1].map { |c| [node(c[0]), node(c[1])] }, node(n[2]), n[3]]
      else
        n.map { |c| node(c) }
      end
    end
  end

  # Pass 2: which variables only ever hold integers. Starts from every
  # assigned scalar and drops a variable when one of its assignments is not
  # provably an integer, until nothing changes.
  class IntInference
    def initialize(tree, undeclared = {})
      @tree = tree
      @undeclared = undeclared
    end

    def int_vars
      @assigns = {}
      @poisoned = {}
      @undeclared.each_key { |k| @poisoned[k] = true }
      collect(@tree)
      ints = {}
      @assigns.each_key { |k| ints[k] = true unless @poisoned[k] }
      changed = true
      while changed
        changed = false
        @assigns.each do |name, rhss|
          next unless ints[name]
          unless rhss.all? { |r| IntInference.int_expr?(r, ints) }
            ints.delete(name)
            changed = true
          end
        end
      end
      ints
    end

    def self.int_expr?(e, ints)
      return false unless e.is_a?(Array)
      case e[0]
      when :num then e[1].is_a?(Integer)
      when :var then e[2] == :scalar && ints[e[1]] ? true : false
      when :binop
        ["+", "-", "%"].include?(e[1]) && int_expr?(e[2], ints) && int_expr?(e[3], ints)
      when :unop then e[1] != "!" && int_expr?(e[2], ints)
      when :postfix then int_expr?(e[2], ints)
      when :arylen then true
      when :assign then int_expr?(e[2], ints) && (e[1] == "=" ? int_expr?(e[3], ints) : true)
      when :call
        if e[1] == "scalar"
          a = e[2][0]
          a && a[0] == :var && a[2] == :array
        else
          e[1] == "length"
        end
      else false
      end
    end

    private

    def add(name, rhs)
      (@assigns[name] ||= []) << rhs
    end

    def collect(n)
      return unless n.is_a?(Array)
      case n[0]
      when :assign
        record_assign(n)
        return
      when :my, :mylist
        n[1].each { |v| @poisoned[v[1]] = true if v[2] == :scalar } if n.size == 3 && !@in_assign
      when :foreach
        var = n[1][0] == :my ? n[1][1][0] : n[1]
        list = n[2]
        range = list[0] == :list && list[1].size == 1 && list[1][0][0] == :range ? list[1][0] : nil
        if range
          add(var[1], range[1])
          add(var[1], range[2])
        else
          @poisoned[var[1]] = true
        end
      end
      n.each { |c| collect(c) }
    end

    def record_assign(n)
      op = n[1]
      lhs = n[2]
      rhs = n[3]
      targets = lhs[0] == :my || lhs[0] == :mylist || lhs[0] == :list ? lhs[1] : [lhs]
      if lhs[0] != :mylist && lhs[0] != :list && targets[0][0] == :var && targets[0][2] == :scalar
        name = targets[0][1]
        if op == "="
          add(name, rhs)
        elsif ["+=", "-=", "*=", "%="].include?(op)
          add(name, [:binop, op[0...-1], targets[0], rhs, n[4]])
        else
          @poisoned[name] = true
        end
      else
        targets.each { |t| @poisoned[t[1]] = true if t[0] == :var && t[2] == :scalar }
      end
      @in_assign = true
      collect(rhs)
      collect(lhs) unless lhs[0] == :my || lhs[0] == :mylist
      @in_assign = false
    end
  end
end

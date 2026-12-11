module Ppism
  # Hand-written recursive descent parser, in the style of prism.
  # One method per precedence level, from the loosest (parse_lowor) to the
  # tightest (parse_postfix), so the method list reads like perlop's table.
  class DescentParser
    LIST_OPS = ["print", "say", "push", "unshift", "join", "printf", "die", "warn", "sprintf",
                "reverse", "sort", "map", "grep", "splice", "split", "return", "bless", "open",
                "unlink", "wantarray", "sprintf", "pack", "unpack"]
    NAMED_UNARY = ["shift", "pop", "scalar", "defined", "length", "lc", "uc", "lcfirst", "ucfirst",
                   "int", "abs", "sqrt", "chr", "ord", "keys", "values", "each", "exists", "delete",
                   "undef", "hex", "oct", "exp", "log", "sin", "cos", "rand", "srand", "chomp", "chop",
                   "ref", "close", "exit", "chdir", "rmdir", "readline", "quotemeta", "fc", "lock",
                   "-e", "-f", "-d", "-s", "-z", "-r", "-w", "-x", "-l"]
    STMT_MODIFIERS = ["if", "unless", "while", "until", "for", "foreach"]
    LOW_OPS = ["or", "and", "not", "xor"]
    ASSIGN_OPS = ["=", "+=", "-=", "*=", "/=", ".=", "%=", "**=", "||=", "&&=", "//=",
                  "x=", "|=", "&=", "^=", "<<=", ">>="]
    EQUALITY_OPS = ["==", "!=", "<=>"]
    EQUALITY_WORDS = ["eq", "ne", "cmp"]
    RELATIONAL_OPS = ["<", ">", "<=", ">="]
    RELATIONAL_WORDS = ["lt", "gt", "le", "ge", "isa"]
    FILEHANDLES = ["STDOUT", "STDERR", "STDIN"]
    SUBSCRIPTS = [:elem, :helem, :index, :hindex]
    DECLARATORS = ["my", "our", "local", "state"]
    # Words that never name a class before `->` (shift->{x} is a call).
    BUILTIN_WORDS = LIST_OPS + NAMED_UNARY + DECLARATORS + ["sub", "do", "eval", "__PACKAGE__", "__SUB__"]

    def initialize(tokens)
      @toks = tokens
      @i = 0
    end

    def parse
      stmts = parse_statements
      error("unexpected #{describe(peek)}") unless peek[0] == :eof
      [:block, stmts, 1]
    end

    private

    # ---- token helpers -------------------------------------------------

    def peek(n = 0)
      @toks[@i + n] || @toks[-1]
    end

    def line
      peek[2]
    end

    def advance
      tok = peek
      @i += 1 if tok[0] != :eof
      tok
    end

    def op?(value, n = 0)
      t = peek(n)
      t[0] == :op && t[1] == value
    end

    def word?(value, n = 0)
      t = peek(n)
      t[0] == :ident && t[1] == value
    end

    def accept_op(value)
      return false unless op?(value)
      advance
      true
    end

    def expect_op(value)
      error("expected '#{value}' but found #{describe(peek)}") unless op?(value)
      advance
    end

    def describe(tok)
      tok[0] == :eof ? "end of input" : "'#{tok[1]}'"
    end

    def error(message)
      raise ParseError.new(message, line)
    end

    # ---- statements ----------------------------------------------------

    def parse_statements
      stmts = []
      until peek[0] == :eof || op?("}")
        if accept_op(";")
          next
        end
        stmt = parse_statement
        stmts << stmt if stmt
      end
      stmts
    end

    def parse_statement
      t = peek
      l = t[2]
      if t[0] == :ident
        if op?(":", 1) && !BUILTIN_WORDS.include?(t[1])
          advance
          advance
          return [:label, t[1], parse_statement, l]
        end
        if DECLARATORS.include?(t[1]) && word?("sub", 1) && peek(2)[0] == :ident
          advance
          return parse_sub
        end
        case t[1]
        when "defer" then return [:defer, (advance; parse_block), l] if op?("{", 1)
        when "class" then return parse_class if peek(1)[0] == :ident
        when "field" then return parse_field if [:scalar, :array, :hash].include?(peek(1)[0])
        when "method"
          if peek(1)[0] == :ident
            advance
            name = advance[1]
            return [:method_def, name, parse_sub_body(l), l]
          end
        when "ADJUST" then return [:adjust, (advance; parse_block), l] if op?("{", 1)
        when "if", "unless" then return parse_if
        when "while", "until" then return parse_while
        when "for", "foreach" then return parse_for
        when "sub" then return parse_sub if peek(1)[0] == :ident
        when "use", "no" then return skip_use
        when "package" then return parse_package
        when "try" then return parse_try if op?("{", 1)
        when "do"
          return parse_do_statement if op?("{", 1)
        end
      elsif op?("{")
        return [:bare_block, parse_block, l]
      elsif op?("...")
        advance
        end_statement
        return [:yada, l]
      end
      stmt = parse_modifiers(parse_simple_statement)
      end_statement
      stmt
    end

    def parse_simple_statement
      l = line
      if word?("return")
        advance
        return [:return, list_end? ? nil : parse_expr, l]
      elsif word?("last") || word?("next") || word?("redo")
        kw = advance[1].to_sym
        if peek[0] == :ident && !STMT_MODIFIERS.include?(peek[1]) && !LOW_OPS.include?(peek[1])
          return [kw, advance[1], l]
        end
        return [kw, l]
      end
      parse_expr
    end

    def parse_modifiers(stmt)
      while peek[0] == :ident && STMT_MODIFIERS.include?(peek[1])
        l = line
        kw = advance[1]
        cond = parse_expr
        body = [:block, [stmt], l]
        stmt = case kw
               when "if" then [:if, [[cond, body]], nil, l]
               when "unless" then [:if, [[[:not, cond, l], body]], nil, l]
               when "while" then [:while, cond, body, l]
               when "until" then [:while, [:not, cond, l], body, l]
               else [:foreach, [:sv, "_", l], as_list(cond, l), body, l]
               end
      end
      stmt
    end

    # do BLOCK while COND runs the block first: it is its own node.
    def parse_do_statement
      l = line
      advance
      block = parse_block
      if word?("while") || word?("until")
        negate = advance[1] == "until"
        cond = parse_expr
        cond = [:not, cond, l] if negate
        end_statement
        return [:do_while, block, cond, l]
      end
      stmt = parse_modifiers(continue_expr([:do_block, block, l]))
      end_statement
      stmt
    end

    # An expression statement that began with a term already parsed.
    def continue_expr(term)
      return term if op?(";") || op?("}") || peek[0] == :eof || (peek[0] == :ident && STMT_MODIFIERS.include?(peek[1]))
      error("unexpected #{describe(peek)}")
    end

    def parse_block
      l = line
      expect_op("{")
      stmts = parse_statements
      expect_op("}")
      [:block, stmts, l]
    end

    def parse_cond
      expect_op("(")
      cond = parse_expr
      expect_op(")")
      cond
    end

    def parse_if
      l = line
      negate = advance[1] == "unless"
      cond = parse_cond
      cond = [:not, cond, l] if negate
      clauses = [[cond, parse_block]]
      else_block = nil
      while word?("elsif")
        advance
        clauses << [parse_cond, parse_block]
      end
      if word?("else")
        advance
        else_block = parse_block
      end
      [:if, clauses, else_block, l]
    end

    def parse_while
      l = line
      negate = advance[1] == "until"
      cond = op?("(") && op?(")", 1) ? (advance; advance; [:num, 1, l]) : parse_cond
      cond = [:not, cond, l] if negate
      [:while, cond, parse_block, l]
    end

    def parse_for
      l = line
      advance
      if word?("my") || word?("our") || word?("state")
        # for our $x walks the global itself (localized); my and state make
        # a fresh lexical.
        kind = advance[1] == "our" ? :our : :my
        var = op?("(") ? parse_decl(:mylist) : [kind, [parse_my_var], l]
        return [:foreach, var, parse_foreach_list, parse_block, l]
      elsif peek[0] == :scalar
        t = advance
        return [:foreach, [:sv, t[1], t[2]], parse_foreach_list, parse_block, l]
      end
      expect_op("(")
      init = op?(";") ? nil : parse_expr
      unless op?(";")
        expect_op(")")
        return [:foreach, [:sv, "_", l], as_list(init, l), parse_block, l]
      end
      expect_op(";")
      cond = op?(";") ? nil : parse_expr
      expect_op(";")
      step = op?(")") ? nil : parse_expr
      expect_op(")")
      [:cfor, init, cond, step, parse_block, l]
    end

    def parse_foreach_list
      l = line
      expect_op("(")
      return [:list, [], l] if accept_op(")")
      list = parse_expr
      expect_op(")")
      as_list(list, l)
    end

    def as_list(expr, l)
      expr[0] == :range ? [:list, [expr], l] : expr
    end

    def parse_sub
      l = line
      advance
      t = advance
      error("expected a sub name but found #{describe(t)}") unless t[0] == :ident
      if accept_op(";")
        return nil
      end
      [:sub, t[1], parse_sub_body(l), l]
    end

    # sub (...) { }: a signature becomes the statements that unpack @_, so
    # the tree needs no node of its own; a prototype like ($$) is dropped.
    def parse_sub_body(l)
      pre = []
      if op?("(")
        advance
        params = []
        defaults = []
        until accept_op(")")
          error("unterminated signature") if peek[0] == :eof
          t = advance
          # $; in a prototype like ($;$) lexes as a special variable; only a
          # named one is a parameter.
          case (sig_name?(t[1]) ? t[0] : nil)
          when :scalar, :array, :hash
            v = t[0] == :scalar ? [:sv, t[1], l] : (t[0] == :array ? [:av, t[1], l] : [:hv, t[1], l])
            params << v
            if accept_op("=") || accept_op("//=")
              defaults << [params.size, v, parse_assign]
            end
          end
          accept_op(",")
        end
        unless params.empty?
          pre << [:assign, "=", [:mylist, params, l], [:av, "_", l], l]
          defaults.each do |count, v, value|
            cond = [:binop, "<", [:av, "_", l], [:num, count, l], l]
            pre << [:if, [[cond, [:block, [[:assign, "=", v, value, l]], l]]], nil, l]
          end
        end
      end
      block = parse_block
      [:block, pre + block[1], block[2]]
    end

    def sig_name?(name)
      c = name.is_a?(String) ? name[0] : nil
      !c.nil? && (c == "_" || (c >= "a" && c <= "z") || (c >= "A" && c <= "Z"))
    end

    # class NAME { ... } or class NAME; up to the next class/package.
    # :isa(Parent) becomes a use_parent statement at the top of the body.
    def parse_class
      l = line
      advance
      name = advance[1]
      advance while peek[0] == :num || peek[0] == :str
      pre = []
      while accept_op(":")
        attr = advance[1]
        if accept_op("(")
          parent = advance
          expect_op(")")
          pre << [:use_parent, [parent[1]], l] if attr == "isa"
        end
      end
      if op?("{")
        block = parse_block
        return [:class, name, [:block, pre + block[1], block[2]], l]
      end
      end_statement
      stmts = []
      until peek[0] == :eof || word?("class") || word?("package")
        if accept_op(";")
          next
        end
        st = parse_statement
        stmts << st if st
      end
      [:class, name, [:block, pre + stmts, l], l]
    end

    def parse_field
      l = line
      advance
      var = parse_my_var
      attrs = []
      while accept_op(":")
        attrs << advance[1]
        if accept_op("(")
          advance until op?(")")
          advance
        end
      end
      default = nil
      if accept_op("=") || accept_op("//=") || accept_op("||=")
        default = parse_assign
      end
      end_statement
      [:field, var, attrs, default, l]
    end

    def parse_package
      l = line
      advance
      t = advance
      error("expected a package name but found #{describe(t)}") unless t[0] == :ident
      if op?("{")
        return [:package_block, t[1], parse_block, l]
      end
      advance while peek[0] == :num || peek[0] == :str
      end_statement
      [:package, t[1], l]
    end

    def parse_try
      l = line
      advance
      body = parse_block
      error("expected 'catch' but found #{describe(peek)}") unless word?("catch")
      advance
      expect_op("(")
      t = advance
      error("expected a variable after catch") unless t[0] == :scalar
      expect_op(")")
      handler = parse_block
      if word?("finally")
        advance
        fin = parse_block
        return [:try, body, [:sv, t[1], t[2]], handler, fin, l]
      end
      [:try, body, [:sv, t[1], t[2]], handler, l]
    end

    # use strict / use warnings / use feature ... change nothing in the subset.
    # use parent / use base set @ISA: [:use_parent, [names], l]. A name is a
    # string, or a double-quoted one with nothing to interpolate in it.
    def skip_use
      l = line
      on = peek[1] == "use"
      advance
      if word?("integer")
        advance
        end_statement
        return [:pragma, "integer", on, l]
      end
      if word?("parent") || word?("base")
        advance
        names = []
        until op?(";") || peek[0] == :eof
          t = advance
          if (t[0] == :str || (t[0] == :dstr && !t[1].match?(/[$@]/))) && !t[1].start_with?("-")
            names << t[1]
          elsif t[0] == :qw
            t[1].each { |w| names << w unless w.start_with?("-") }
          end
        end
        accept_op(";")
        return [:use_parent, names, l]
      end
      advance until op?(";") || peek[0] == :eof
      accept_op(";")
      nil
    end

    def end_statement
      return if accept_op(";")
      return if op?("}") || peek[0] == :eof
      error("expected ';' but found #{describe(peek)}")
    end

    # ---- expressions, loosest first ------------------------------------

    def parse_expr
      parse_lowor
    end

    def parse_lowor
      left = parse_lowand
      while word?("or") || word?("xor")
        op = advance[1]
        l = line
        right = parse_lowand
        left = op == "or" ? [:or, left, right, l] : [:binop, "xor", left, right, l]
      end
      left
    end

    def parse_lowand
      left = parse_lownot
      while word?("and")
        advance
        l = line
        left = [:and, left, parse_lownot, l]
      end
      left
    end

    def parse_lownot
      if word?("not")
        l = line
        advance
        return [:not, parse_lownot, l]
      end
      parse_comma
    end

    def parse_comma
      l = line
      first = parse_assign
      return first unless op?(",") || op?("=>")
      items = [first]
      while accept_op(",") || accept_op("=>")
        break if list_end?
        items << parse_assign
      end
      [:list, items, l]
    end

    def list_end?
      t = peek
      return true if t[0] == :eof
      return true if t[0] == :op && (t[1] == ";" || t[1] == ")" || t[1] == "}" || t[1] == "]" || t[1] == ":")
      t[0] == :ident && (STMT_MODIFIERS.include?(t[1]) || LOW_OPS.include?(t[1]))
    end

    def parse_assign
      l = line
      left = parse_ternary
      t = peek
      if t[0] == :op && ASSIGN_OPS.include?(t[1])
        advance
        return [:assign, t[1], left, parse_assign, l]
      end
      left
    end

    def parse_ternary
      l = line
      cond = parse_range
      return cond unless accept_op("?")
      then_part = parse_assign
      expect_op(":")
      [:cond, cond, then_part, parse_assign, l]
    end

    def parse_range
      l = line
      left = parse_oror
      return left unless accept_op("..") || accept_op("...")
      [:range, left, parse_oror, l]
    end

    def parse_oror
      left = parse_andand
      while op?("||") || op?("//") || op?("^^")
        l = line
        o = advance[1]
        right = parse_andand
        left = case o
               when "||" then [:or, left, right, l]
               when "//" then [:or_d, left, right, l]
               else [:binop, "^^", left, right, l]
               end
      end
      left
    end

    def parse_andand
      left = parse_bitor
      while op?("&&")
        l = line
        advance
        left = [:and, left, parse_bitor, l]
      end
      left
    end

    def parse_bitor
      left = parse_bitand
      while (o = binop_here(["|", "^"], []))
        l = line
        advance
        left = [:binop, o, left, parse_bitand, l]
      end
      left
    end

    def parse_bitand
      left = parse_equality
      while (o = binop_here(["&"], []))
        l = line
        advance
        left = [:binop, o, left, parse_equality, l]
      end
      left
    end

    def parse_equality
      left = parse_relational
      while (o = binop_here(EQUALITY_OPS, EQUALITY_WORDS))
        l = line
        advance
        left = [:binop, o, left, parse_relational, l]
      end
      left
    end

    def parse_relational
      left = parse_shift
      while (o = binop_here(RELATIONAL_OPS, RELATIONAL_WORDS))
        l = line
        advance
        right = o == "isa" && peek[0] == :ident ? [:str, advance[1], l] : parse_shift
        left = [:binop, o, left, right, l]
      end
      left
    end

    def parse_shift
      left = parse_additive
      while (o = binop_here(["<<", ">>"], []))
        l = line
        advance
        left = [:binop, o, left, parse_additive, l]
      end
      left
    end

    def parse_additive
      left = parse_multiplicative
      while (o = binop_here(["+", "-", "."], []))
        l = line
        advance
        left = [:binop, o, left, parse_multiplicative, l]
      end
      left
    end

    def parse_multiplicative
      left = parse_binding
      while (o = binop_here(["*", "/", "%"], ["x"]))
        l = line
        advance
        left = [:binop, o, left, parse_binding, l]
      end
      left
    end

    def parse_binding
      left = parse_unary
      while op?("=~") || op?("!~")
        l = line
        o = advance[1]
        left = [:bind, o, left, parse_unary, l]
      end
      left
    end

    def parse_unary
      l = line
      if accept_op("!")
        return [:not, parse_unary, l]
      elsif accept_op("-")
        return [:unop, "-", parse_unary, l]
      elsif accept_op("+")
        return parse_unary
      elsif accept_op("~")
        return [:unop, "~", parse_unary, l]
      elsif accept_op("\\")
        if accept_op("&")
          t = advance
          return [:ref, [:funcref, t[1], l], l]
        end
        return [:ref, parse_unary, l]
      end
      parse_pow
    end

    def parse_pow
      l = line
      base = parse_incdec
      return base unless accept_op("**")
      [:binop, "**", base, parse_unary, l]
    end

    def parse_incdec
      l = line
      if op?("++") || op?("--")
        o = advance[1]
        return [:unop, o, parse_incdec, l]
      end
      term = parse_postfix
      if op?("++") || op?("--")
        return [:postfix, advance[1], term, l]
      end
      term
    end

    def binop_here(ops, words)
      t = peek
      return t[1] if t[0] == :op && ops.include?(t[1])
      return t[1] if t[0] == :ident && words.include?(t[1])
      nil
    end

    # ---- terms and their subscripts -------------------------------------

    # Arrows chain subscripts, calls and methods onto a term; between two
    # subscripts the arrow may be left out ($r->[0][1], $m[1][0]).
    def parse_postfix
      term = parse_primary
      loop do
        l = line
        if op?("->")
          advance
          if accept_op("[")
            term = [:index, term, close_subscript("]"), l]
          elsif op?("{")
            term = [:hindex, term, parse_hash_key, l]
          elsif accept_op("(")
            term = [:call_ref, term, call_args_until_paren, l]
          elsif op?("@*") || op?("%*") || op?("$*")
            term = [:deref, advance[1][0], term, l]
          elsif op?("@") && op?("[", 1)
            advance
            advance
            term = [:aslice_ref, term, as_index_list(close_subscript("]"), l), l]
          elsif op?("@") && op?("{", 1)
            advance
            advance
            term = [:hslice_ref, term, as_index_list(close_subscript("}"), l), l]
          elsif peek[0] == :ident
            name = advance[1]
            args = accept_op("(") ? call_args_until_paren : []
            term = [:method, term, name, args, l]
          else
            error("unexpected #{describe(peek)} after '->'")
          end
        elsif SUBSCRIPTS.include?(term[0]) && accept_op("[")
          term = [:index, term, close_subscript("]"), l]
        elsif SUBSCRIPTS.include?(term[0]) && op?("{")
          term = [:hindex, term, parse_hash_key, l]
        else
          return term
        end
      end
    end

    def close_subscript(close)
      e = parse_expr
      expect_op(close)
      e
    end

    # {word} and {-word} are strings; anything else is an expression.
    def parse_hash_key
      l = line
      expect_op("{")
      if peek[0] == :ident && op?("}", 1)
        key = [:str, advance[1], l]
      elsif op?("-") && peek(1)[0] == :ident && op?("}", 2)
        advance
        key = [:str, "-" + advance[1], l]
      else
        key = parse_expr
      end
      expect_op("}")
      key
    end

    def call_args_until_paren
      return [] if accept_op(")")
      args = list_items(parse_expr)
      expect_op(")")
      args
    end

    def parse_primary
      t = peek
      l = t[2]
      case t[0]
      when :num
        advance
        [:num, t[1], l]
      when :str
        advance
        [:str, t[1], l]
      when :dstr
        advance
        parse_interpolation(t[1], l)
      when :scalar
        advance
        if op?("[")
          advance
          [:elem, t[1], close_subscript("]"), l]
        elsif op?("{")
          [:helem, t[1], parse_hash_key, l]
        else
          [:sv, t[1], l]
        end
      when :array
        advance
        if accept_op("[")
          [:slice, t[1], as_index_list(close_subscript("]"), l), l]
        elsif op?("{")
          [:hslice, t[1], as_index_list(parse_hash_key, l), l]
        else
          [:av, t[1], l]
        end
      when :hash
        advance
        if accept_op("{")
          [:kvslice, t[1], as_index_list(close_subscript("}"), l), l]
        elsif accept_op("[")
          [:kvslice_index, t[1], as_index_list(close_subscript("]"), l), l]
        else
          [:hv, t[1], l]
        end
      when :arylen
        advance
        [:arylen, t[1], l]
      when :qw
        advance
        [:list, t[1].map { |w| [:str, w, l] }, l]
      when :match
        advance
        [:match, Interpolation.parse(t[1][0], l, regex: true), t[1][1], l]
      when :qr
        advance
        [:qr, Interpolation.parse(t[1][0], l, regex: true), t[1][1], l]
      when :subst
        advance
        pat, repl, flags = t[1]
        repl_node = flags.include?("e") ? [:code, Interpolation.parse_code(repl, l), l] : Interpolation.parse(repl, l)
        [:subst, Interpolation.parse(pat, l, regex: true), repl_node, flags, l]
      when :trans
        advance
        [:trans, t[1][0], t[1][1], t[1][2], l]
      when :readline
        advance
        name = t[1]
        name.start_with?("$") ? [:readline, [:sv, name[1..-1], l], l] : [:readline, name, l]
      when :ident
        parse_word
      when :op
        parse_op_term(t, l)
      else
        error("unexpected #{describe(t)}")
      end
    end

    def as_index_list(e, l)
      e[0] == :list ? e : [:list, [e], l]
    end

    def parse_op_term(t, l)
      case t[1]
      when "(" then parse_paren
      when "[" then
        advance
        return [:anon_array, [], l] if accept_op("]")
        [:anon_array, list_items(close_subscript("]")), l]
      when "{"
        advance
        return [:anon_hash, [], l] if accept_op("}")
        [:anon_hash, list_items(close_subscript("}")), l]
      when "$", "@", "%", "$#"
        advance
        inner = deref_target(l)
        if inner[0] == :ident_name
          return [{ "$" => :sv, "@" => :av, "%" => :hv, "$#" => :arylen }[t[1]], inner[1], l]
        end
        node = [:deref, t[1], inner, l]
        if t[1] == "$" && accept_op("[")
          return [:index, inner, close_subscript("]"), l]
        elsif t[1] == "$" && op?("{")
          return [:hindex, inner, parse_hash_key, l]
        end
        node
      when "&"
        advance
        if peek[0] == :ident
          name = advance[1]
          return [:call, name, accept_op("(") ? call_args_until_paren : [], l]
        end
        target = deref_target(l)
        [:call_ref, target, accept_op("(") ? call_args_until_paren : [], l]
      else
        error("unexpected #{describe(t)}")
      end
    end

    # After a deref sigil: $name, ${ expr } or ${name}.
    def deref_target(l)
      if peek[0] == :scalar
        t = advance
        return [:sv, t[1], t[2]]
      end
      expect_op("{")
      if peek[0] == :ident && op?("}", 1)
        name = advance[1]
        advance
        return [:ident_name, name]
      end
      e = parse_expr
      expect_op("}")
      e
    end

    # A parenthesized expression is a list only when it is one in Perl's eyes:
    # it is empty, has a comma, is a range, or is repeated with x. Otherwise
    # the parens just group. (LIST)[...] is a list slice.
    def parse_paren
      l = line
      expect_op("(")
      if accept_op(")")
        inner = [:list, [], l]
      else
        inner = parse_expr
        expect_op(")")
      end
      if accept_op("[")
        return [:lslice, as_index_list(inner, l), as_index_list(close_subscript("]"), l), l]
      end
      return inner if inner[0] == :list
      return [:list, [inner], l] if inner[0] == :range || word?("x")
      inner
    end

    def parse_word
      t = peek
      name = t[1]
      l = t[2]
      if op?("=>", 1)
        advance
        return [:str, name, l]
      end
      advance
      return parse_decl(name.to_sym) if DECLARATORS.include?(name)
      case name
      when "sub" then return [:anon_sub, parse_sub_body(l), l]
      when "do" then return [:do_block, parse_block, l] if op?("{")
      when "eval" then return [:eval_block, parse_block, l] if op?("{")
      when "map", "grep", "sort" then return parse_block_list_op(name, l)
      when "first", "any", "all", "none", "reduce" then return parse_block_list_op(name, l) if op?("{")
      when "print", "say", "printf" then return parse_print(name, l)
      when "__PACKAGE__" then return [:package_name, l]
      when "__SUB__" then return [:call, name, [], l]
      # $x or return 0, $x and last: control words inside an expression.
      when "return" then return [:return, list_end? ? nil : parse_comma, l]
      when "last", "next", "redo"
        if peek[0] == :ident && !STMT_MODIFIERS.include?(peek[1]) && !LOW_OPS.include?(peek[1])
          return [name.to_sym, advance[1], l]
        end
        return [name.to_sym, l]
      # `not` binds loosely even after `=`: $x = not 1.
      when "not" then return [:not, parse_assign, l]
      end
      if op?("->") && !BUILTIN_WORDS.include?(name)
        return [:str, name, l]
      end
      if op?("(")
        advance
        args = op?(")") ? [] : list_items(parse_expr)
        expect_op(")")
        return [:call, name, args, l]
      end
      if NAMED_UNARY.include?(name)
        return [:call, name, [], l] if list_end? || op?(",") || op?("=") || op?("?") || binop_after_word?
        return [:call, name, [parse_shift], l]
      end
      return [:call, name, [], l] if list_end? || op?("=") || op?(",") || binop_after_word?
      [:call, name, list_items(parse_comma), l]
    end

    # `shift + 1`, `time > 5`: an operator right after the word ends the call.
    def binop_after_word?
      t = peek
      return false unless t[0] == :op
      ["==", "!=", "<", ">", "<=", ">=", "<=>", "+", "*", "/", ".", "||", "&&", "//", "?", "=~", "x", "**", "|", "^", ">>", "<<"].include?(t[1]) ||
        (t[1] == "-" && peek(1)[0] != :num && peek(1)[0] != :scalar)
    end

    def list_items(expr)
      expr[0] == :list ? expr[1] : [expr]
    end

    # map/grep/sort BLOCK LIST, map/grep EXPR, LIST, sort SUBNAME LIST.
    # The function is always the first argument: [:block_fn, block, l] or
    # [:funcref, name, l].
    def parse_block_list_op(name, l)
      paren = accept_op("(")
      fn = nil
      if op?("{")
        bl = line
        fn = [:block_fn, parse_block, bl]
        accept_op(",")
      elsif name == "sort" && peek[0] == :ident && !BUILTIN_WORDS.include?(peek[1]) && !op?("->", 1) && !op?(",", 1)
        fn = [:funcref, advance[1], l]
      end
      rest = if paren
               op?(")") ? [] : list_items(parse_expr)
             else
               list_end? ? [] : list_items(parse_comma)
             end
      expect_op(")") if paren
      if fn.nil? && name != "sort"
        error("#{name} needs a block or an expression") if rest.empty?
        first = rest.shift
        fn = [:block_fn, [:block, [first], first[-1]], first[-1]]
      end
      [:call, name, fn ? [fn] + rest : rest, l]
    end

    # print STDERR LIST, print $fh LIST, print {$fh} LIST: the handle is
    # the first argument as [:fh, name_or_expr, l].
    def parse_print(name, l)
      paren = accept_op("(")
      fh = nil
      t = peek
      if t[0] == :ident && (FILEHANDLES.include?(t[1]) || upper_word?(t[1])) && !op?("(", 1) && !op?(",", 1) && !op?("->", 1) && !op?(";", 1)
        advance
        fh = [:fh, t[1], l]
      elsif op?("{")
        advance
        fh = [:fh, parse_expr, l]
        expect_op("}")
      elsif t[0] == :scalar && term_start?(peek(1))
        advance
        fh = [:fh, [:sv, t[1], t[2]], l]
      end
      args = if paren
               op?(")") ? [] : list_items(parse_expr)
             else
               list_end? ? [] : list_items(parse_comma)
             end
      expect_op(")") if paren
      [:call, name, fh ? [fh] + args : args, l]
    end

    def upper_word?(w)
      return false if w.empty?
      w.each_char { |c| return false unless (c >= "A" && c <= "Z") || c == "_" }
      true
    end

    def term_start?(t)
      [:num, :str, :dstr, :scalar, :array, :hash, :qw].include?(t[0])
    end

    # my / our / local / state, with or without parentheses. `my (...)`
    # assigns a list and `my $x` a scalar (my $n = @a counts), so the tree
    # keeps them apart as :mylist and :my; the others keep their keyword.
    def parse_decl(kind)
      l = line
      if kind == :local
        return [:local, [parse_postfix], l] unless op?("(")
      end
      list = op?("(")
      vars = []
      if accept_op("(")
        until accept_op(")")
          vars << (kind == :local ? parse_postfix : parse_my_var)
          accept_op(",")
        end
      else
        vars << parse_my_var
      end
      return [list ? :mylist : :my, vars, l] if kind == :my || kind == :mylist
      [kind, vars, l]
    end

    def parse_my_var
      t = advance
      case t[0]
      when :scalar then [:sv, t[1], t[2]]
      when :array then [:av, t[1], t[2]]
      when :hash then [:hv, t[1], t[2]]
      else
        @i -= 1
        error("expected a variable after 'my' but found #{describe(t)}")
      end
    end

    def parse_interpolation(raw, l)
      Interpolation.parse(raw, l)
    end
  end
end

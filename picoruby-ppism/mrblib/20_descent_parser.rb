module Ppism
  # Hand-written recursive descent parser, in the style of prism.
  # One method per precedence level, from the loosest (parse_lowor) to the
  # tightest (parse_primary), so the method list reads like perlop's table.
  class DescentParser
    LIST_OPS = ["print", "say", "push", "unshift", "join", "printf", "die", "warn", "sprintf"]
    NAMED_UNARY = ["shift", "pop", "scalar", "defined", "length", "lc", "uc", "int", "abs",
                   "sqrt", "chr", "ord", "keys", "values", "exists", "delete", "reverse", "sort", "undef"]
    STMT_MODIFIERS = ["if", "unless", "while", "until", "for", "foreach"]
    LOW_OPS = ["or", "and", "not", "xor"]
    ASSIGN_OPS = ["=", "+=", "-=", "*=", "/=", ".=", "%=", "**=", "||=", "&&="]
    EQUALITY_OPS = ["==", "!=", "<=>"]
    EQUALITY_WORDS = ["eq", "ne", "cmp"]
    RELATIONAL_OPS = ["<", ">", "<=", ">="]
    RELATIONAL_WORDS = ["lt", "gt", "le", "ge"]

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
      if t[0] == :ident
        case t[1]
        when "if", "unless" then return parse_if
        when "while", "until" then return parse_while
        when "for", "foreach" then return parse_for
        when "sub" then return parse_sub
        when "use", "no" then return skip_use
        end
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
      elsif word?("last") || word?("next")
        return [advance[1].to_sym, l]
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
      cond = parse_cond
      cond = [:not, cond, l] if negate
      [:while, cond, parse_block, l]
    end

    def parse_for
      l = line
      advance
      if word?("my")
        advance
        var = [:my, [parse_my_var], l]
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
      [:sub, t[1], parse_block, l]
    end

    # use strict / use warnings / use feature ... change nothing in the subset.
    def skip_use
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
      return true if t[0] == :op && (t[1] == ";" || t[1] == ")" || t[1] == "}" || t[1] == "]")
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
      return left unless accept_op("..")
      [:range, left, parse_oror, l]
    end

    def parse_oror
      left = parse_andand
      while op?("||")
        l = line
        advance
        left = [:or, left, parse_andand, l]
      end
      left
    end

    def parse_andand
      left = parse_equality
      while op?("&&")
        l = line
        advance
        left = [:and, left, parse_equality, l]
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
      left = parse_additive
      while (o = binop_here(RELATIONAL_OPS, RELATIONAL_WORDS))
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

    # =~ and !~ come with regexes in stage 2; the level is kept so the
    # method list still mirrors perlop.
    def parse_binding
      parse_unary
    end

    def parse_unary
      l = line
      if accept_op("!")
        return [:not, parse_unary, l]
      elsif accept_op("-")
        return [:unop, "-", parse_unary, l]
      elsif accept_op("+")
        return parse_unary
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
      term = parse_primary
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

    # ---- terms ---------------------------------------------------------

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
          index = parse_expr
          expect_op("]")
          [:elem, t[1], index, l]
        else
          [:sv, t[1], l]
        end
      when :array
        advance
        [:av, t[1], l]
      when :arylen
        advance
        [:arylen, t[1], l]
      when :qw
        advance
        [:list, t[1].map { |w| [:str, w, l] }, l]
      when :ident
        parse_word
      when :op
        if t[1] == "("
          parse_paren
        else
          error("unexpected #{describe(t)}")
        end
      else
        error("unexpected #{describe(t)}")
      end
    end

    # A parenthesized expression is a list only when it is one in Perl's eyes:
    # it is empty, has a comma, or is a range. Otherwise the parens just group.
    def parse_paren
      l = line
      expect_op("(")
      if accept_op(")")
        return [:list, [], l]
      end
      inner = parse_expr
      expect_op(")")
      return inner if inner[0] == :list
      return [:list, [inner], l] if inner[0] == :range
      inner
    end

    def parse_word
      t = advance
      name = t[1]
      l = t[2]
      return parse_my(l) if name == "my"
      if op?("(")
        advance
        args = op?(")") ? [] : list_items(parse_expr)
        expect_op(")")
        return [:call, name, args, l]
      end
      if NAMED_UNARY.include?(name)
        return [:call, name, [], l] if list_end? || op?(",")
        return [:call, name, [parse_additive], l]
      end
      return [:call, name, [], l] if list_end?
      [:call, name, list_items(parse_comma), l]
    end

    def list_items(expr)
      expr[0] == :list ? expr[1] : [expr]
    end

    # my ($x) and my $x differ in Perl: the first assigns a list, the second a
    # scalar (my $n = @a counts). The tree keeps them apart.
    def parse_my(l)
      return [:my, [parse_my_var], l] unless accept_op("(")
      vars = []
      until accept_op(")")
        vars << parse_my_var
        accept_op(",")
      end
      [:mylist, vars, l]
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

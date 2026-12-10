# Racc grammar for the Perl subset. It must give the trees DescentParser
# gives (docs/parser-contract.md), so the shapes below follow
# 20_descent_parser.rb rather than perly.y.
#
# Values: a terminal is [value, line]. An expression nonterminal is
# [node, first_line], where first_line is the line of its first token.
# The pair is needed because descent stamps some nodes with a line that the
# child node does not carry: `(` of a grouping paren, or the first token of
# the right operand of `or` / `and`.
#
# Regenerate 31_racc_parser.rb with `rake generate:racc`.

class Ppism::RaccParser < Ppism::RaccRuntime::Parser
  prechigh
    right POW
    right '!' UNARY
    left MULOP
    left '+' '-' '.'
    nonassoc NUNARY
    left RELOP
    left EQOP
    left ANDAND
    left OROR
    nonassoc DOTDOT
    right '?'
    right ASSIGN
    left ','
    nonassoc WORD LISTOP
    right NOT
    left AND
    left OR XOR
  preclow

  token NUM STR DSTR SCALAR ARRAY HASH ARYLEN QW
        WORD NUNARY CALL_LP MY SUB RETURN LAST NEXT
        IF UNLESS ELSIF ELSE WHILE UNTIL FOR
        AND OR XOR NOT ASSIGN EQOP RELOP MULOP ANDAND OROR DOTDOT POW INC DEC
rule
  program: body { result = [:block, val[0], 1] }

  # A simple statement needs `;` unless the block (or the input) ends right
  # after it; compound statements never need one.
  body: stmts
      | stmts simple { result = val[0] + [val[1]] }

  stmts: { result = [] }
       | stmts ';'
       | stmts compound { result = val[0] + [val[1]] }
       | stmts simple ';' { result = val[0] + [val[1]] }

  block: '{' body '}' { result = [:block, val[1], val[0][1]] }

  # ---- compound statements -------------------------------------------

  compound: IF cond block elsifs else_opt
              { result = [:if, [[val[1], val[2]]] + val[3], val[4], val[0][1]] }
          | UNLESS cond block elsifs else_opt
              { l = val[0][1]; result = [:if, [[[:not, val[1], l], val[2]]] + val[3], val[4], l] }
          | WHILE cond block { result = [:while, val[1], val[2], val[0][1]] }
          | UNTIL cond block { l = val[0][1]; result = [:while, [:not, val[1], l], val[2], l] }
          | FOR MY myvar foreach_list block
              { l = val[0][1]; result = [:foreach, [:my, [val[2]], l], val[3], val[4], l] }
          | FOR SCALAR foreach_list block
              { result = [:foreach, [:sv, val[1][0], val[1][1]], val[2], val[3], val[0][1]] }
          | FOR '(' lexpr ')' block
              { l = val[0][1]; result = [:foreach, [:sv, "_", l], as_list(val[2][0], l), val[4], l] }
          | FOR '(' opt_lexpr ';' opt_lexpr ';' opt_lexpr ')' block
              { result = [:cfor, val[2], val[4], val[6], val[8], val[0][1]] }
          | SUB subname block { result = [:sub, val[1], val[2], val[0][1]] }

  cond: '(' lexpr ')' { result = val[1][0] }

  elsifs: { result = [] }
        | elsifs ELSIF cond block { result = val[0] + [[val[2], val[3]]] }

  else_opt: { result = nil }
          | ELSE block { result = val[1] }

  foreach_list: '(' ')' { result = [:list, [], val[0][1]] }
              | '(' lexpr ')' { result = as_list(val[1][0], val[0][1]) }

  opt_lexpr: { result = nil }
           | lexpr { result = val[0][0] }

  subname: WORD { result = val[0][0] }
         | NUNARY { result = val[0][0] }

  # ---- simple statements and their modifiers --------------------------

  simple: RETURN { result = [:return, nil, val[0][1]] }
        | RETURN lexpr { result = [:return, val[1][0], val[0][1]] }
        | LAST { result = [:last, val[0][1]] }
        | NEXT { result = [:next, val[0][1]] }
        | lexpr { result = val[0][0] }
        | simple IF lexpr
            { l = val[1][1]; result = [:if, [[val[2][0], [:block, [val[0]], l]]], nil, l] }
        | simple UNLESS lexpr
            { l = val[1][1]; result = [:if, [[[:not, val[2][0], l], [:block, [val[0]], l]]], nil, l] }
        | simple WHILE lexpr
            { l = val[1][1]; result = [:while, val[2][0], [:block, [val[0]], l], l] }
        | simple UNTIL lexpr
            { l = val[1][1]; result = [:while, [:not, val[2][0], l], [:block, [val[0]], l], l] }
        | simple FOR lexpr
            { l = val[1][1]; result = [:foreach, [:sv, "_", l], as_list(val[2][0], l), [:block, [val[0]], l], l] }

  # ---- expressions ----------------------------------------------------

  # The low-precedence words. Descent stamps `or` / `and` / `xor` with the
  # line of the right operand's first token, so that is val[2][1] here.
  lexpr: lexpr OR lexpr { result = [[:or, val[0][0], val[2][0], val[2][1]], val[0][1]] }
       | lexpr XOR lexpr { result = [[:binop, "xor", val[0][0], val[2][0], val[2][1]], val[0][1]] }
       | lexpr AND lexpr { result = [[:and, val[0][0], val[2][0], val[2][1]], val[0][1]] }
       | NOT lexpr { result = [[:not, val[1][0], val[0][1]], val[0][1]] }
       | comma

  # A comma makes a list; a trailing comma is allowed before whatever may end
  # a list. `comma: e` gets LISTOP so that, inside the arguments of a list
  # operator, the next `,` is shifted: `foo 1, 2` takes both.
  comma: e =LISTOP
       | items =LISTOP { result = [[:list, val[0][0], val[0][1]], val[0][1]] }
       | items ',' { result = [[:list, val[0][0], val[0][1]], val[0][1]] }
       | e ',' { result = [[:list, [val[0][0]], val[0][1]], val[0][1]] }

  items: e ',' e { result = [[val[0][0], val[2][0]], val[0][1]] }
       | items ',' e { result = [val[0][0] + [val[2][0]], val[0][1]] }

  e: e ASSIGN e { result = [[:assign, val[1][0], val[0][0], val[2][0], val[0][1]], val[0][1]] }
   # Descent reads the else part as an assignment (`$a ? 1 : $b = 2` assigns
   # to $b), so the rule is as loose as ASSIGN instead of as tight as '?'.
   | e '?' e ':' e =ASSIGN
       { result = [[:cond, val[0][0], val[2][0], val[4][0], val[0][1]], val[0][1]] }
   | e DOTDOT e { result = [[:range, val[0][0], val[2][0], val[0][1]], val[0][1]] }
   | e OROR e { result = [[:or, val[0][0], val[2][0], val[1][1]], val[0][1]] }
   | e ANDAND e { result = [[:and, val[0][0], val[2][0], val[1][1]], val[0][1]] }
   | e EQOP e { result = binop(val) }
   | e RELOP e { result = binop(val) }
   | e '+' e { result = binop(val) }
   | e '-' e { result = binop(val) }
   | e '.' e { result = binop(val) }
   | e MULOP e { result = binop(val) }
   # Descent stamps `**` with the base's first line, not the operator's.
   | e POW e { result = [[:binop, "**", val[0][0], val[2][0], val[0][1]], val[0][1]] }
   | '!' e { result = [[:not, val[1][0], val[0][1]], val[0][1]] }
   | '-' e =UNARY { result = [[:unop, "-", val[1][0], val[0][1]], val[0][1]] }
   | '+' e =UNARY { result = [val[1][0], val[0][1]] }
   # Named unary operators take one argument at additive precedence
   # (`length $s > 3` compares the length), list operators take the rest of
   # the list. Bare, they lose to a following `-` / `+`, which then starts
   # the argument, as in descent.
   | NUNARY { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
   | NUNARY e { result = [[:call, val[0][0], [val[1][0]], val[0][1]], val[0][1]] }
   | WORD { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
   | WORD comma { result = [[:call, val[0][0], list_items(val[1][0]), val[0][1]], val[0][1]] }
   | incdec

  incdec: INC incdec { result = [[:unop, "++", val[1][0], val[0][1]], val[0][1]] }
        | DEC incdec { result = [[:unop, "--", val[1][0], val[0][1]], val[0][1]] }
        | primary
        | primary INC { result = [[:postfix, "++", val[0][0], val[0][1]], val[0][1]] }
        | primary DEC { result = [[:postfix, "--", val[0][0], val[0][1]], val[0][1]] }

  primary: NUM { result = [[:num, val[0][0], val[0][1]], val[0][1]] }
         | STR { result = [[:str, val[0][0], val[0][1]], val[0][1]] }
         | DSTR { result = [Ppism::Interpolation.parse(val[0][0], val[0][1]), val[0][1]] }
         | SCALAR { result = [[:sv, val[0][0], val[0][1]], val[0][1]] }
         | SCALAR '[' lexpr ']' { result = [[:elem, val[0][0], val[2][0], val[0][1]], val[0][1]] }
         | ARRAY { result = [[:av, val[0][0], val[0][1]], val[0][1]] }
         | ARYLEN { result = [[:arylen, val[0][0], val[0][1]], val[0][1]] }
         | QW { l = val[0][1]; result = [[:list, val[0][0].map { |w| [:str, w, l] }, l], l] }
         | '(' ')' { result = [[:list, [], val[0][1]], val[0][1]] }
         | '(' lexpr ')' { result = [paren(val[1][0], val[0][1]), val[0][1]] }
         | WORD CALL_LP ')' { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         | WORD CALL_LP lexpr ')' { result = [[:call, val[0][0], list_items(val[2][0]), val[0][1]], val[0][1]] }
         | NUNARY CALL_LP ')' { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         | NUNARY CALL_LP lexpr ')' { result = [[:call, val[0][0], list_items(val[2][0]), val[0][1]], val[0][1]] }
         | MY myvar { result = [[:my, [val[1]], val[0][1]], val[0][1]] }
         # `my ($x)` assigns a list and `my $x` a scalar, so they stay apart.
         | MY '(' myvars ')' { result = [[:mylist, val[2], val[0][1]], val[0][1]] }

  # Descent lets the commas between `my (...)` variables be left out.
  myvars: { result = [] }
        | myvars myvar { result = val[0] + [val[1]] }
        | myvars myvar ',' { result = val[0] + [val[1]] }

  myvar: SCALAR { result = [:sv, val[0][0], val[0][1]] }
       | ARRAY { result = [:av, val[0][0], val[0][1]] }
       | HASH { result = [:hv, val[0][0], val[0][1]] }
end

---- footer

module Ppism
  class RaccParser
    NAMED_UNARY = ["shift", "pop", "scalar", "defined", "length", "lc", "uc", "int", "abs",
                   "sqrt", "chr", "ord", "keys", "values", "exists", "delete", "reverse", "sort", "undef"]
    KEYWORDS = {
      "my" => :MY, "sub" => :SUB, "return" => :RETURN, "last" => :LAST, "next" => :NEXT,
      "if" => :IF, "unless" => :UNLESS, "elsif" => :ELSIF, "else" => :ELSE,
      "while" => :WHILE, "until" => :UNTIL, "for" => :FOR, "foreach" => :FOR,
      "and" => :AND, "or" => :OR, "xor" => :XOR, "not" => :NOT,
      "x" => :MULOP, "eq" => :EQOP, "ne" => :EQOP, "cmp" => :EQOP,
      "lt" => :RELOP, "gt" => :RELOP, "le" => :RELOP, "ge" => :RELOP,
    }
    OPS = {
      "=" => :ASSIGN, "+=" => :ASSIGN, "-=" => :ASSIGN, "*=" => :ASSIGN, "/=" => :ASSIGN,
      ".=" => :ASSIGN, "%=" => :ASSIGN, "**=" => :ASSIGN, "||=" => :ASSIGN, "&&=" => :ASSIGN,
      "==" => :EQOP, "!=" => :EQOP, "<=>" => :EQOP,
      "<" => :RELOP, ">" => :RELOP, "<=" => :RELOP, ">=" => :RELOP,
      "*" => :MULOP, "/" => :MULOP, "%" => :MULOP,
      "&&" => :ANDAND, "||" => :OROR, ".." => :DOTDOT, "**" => :POW,
      "++" => :INC, "--" => :DEC, "=>" => ",",
    }
    TYPES = { num: :NUM, str: :STR, dstr: :DSTR, scalar: :SCALAR, array: :ARRAY,
              hash: :HASH, arylen: :ARYLEN, qw: :QW }
    OP_WORDS = [:MULOP, :EQOP, :RELOP]
    VALUE_ENDS = [:NUM, :STR, :DSTR, :SCALAR, :ARRAY, :HASH, :ARYLEN, :QW, ")", "]", :INC, :DEC]

    def initialize(tokens)
      @queue = translate(tokens)
      @pos = 0
    end

    def parse
      do_parse
    end

    def next_token
      tok = @queue[@pos]
      @pos += 1
      tok
    end

    def on_error(t, val, vstack)
      desc = val[0].nil? ? "end of input" : "'#{val[0]}'"
      raise ParseError.new("unexpected #{desc}", val[1])
    end

    private

    # Lexer tokens become [terminal, [value, line]]. Two things descent
    # decides by looking around are decided here instead, because a grammar
    # cannot see them:
    # - `(` right after a word is a call's paren (CALL_LP), never a group,
    #   so `foo (1), 2` passes (1) only, as descent does.
    # - `use` / `no` at the start of a statement are dropped up to and
    #   including `;`, the same tokens descent's skip_use drops. Their
    #   arguments are not Perl expressions in the subset, so they are not
    #   given to the grammar at all.
    def translate(tokens)
      out = []
      prev = nil
      i = 0
      while i < tokens.size
        type, value, line = tokens[i]
        if type == :eof
          out << [false, [nil, line]]
          break
        end
        if type == :ident && (value == "use" || value == "no") && statement_start?(prev)
          i += 1 until tokens[i][0] == :eof || (tokens[i][0] == :op && tokens[i][1] == ";")
          i += 1 if tokens[i][0] == :op
          next
        end
        term = terminal(type, value)
        term = :WORD if type == :ident && OP_WORDS.include?(term) && !after_value?(prev)
        # After `sub` comes the name, whatever word it is (descent reads `sub if`).
        term = :WORD if type == :ident && prev && prev[0] == :SUB
        if term == "(" && prev && (prev[0] == :WORD || prev[0] == :NUNARY)
          term = :CALL_LP
        end
        tok = [term, [value, line]]
        out << tok
        prev = tok
        i += 1
      end
      out
    end

    # `x`, `eq`, ... are operators only where descent looks for an operator:
    # right after a value. Elsewhere descent reads them as a call (`x(1)`,
    # and `foo x 3` where `x 3` is foo's argument).
    def after_value?(prev)
      prev && VALUE_ENDS.include?(prev[0])
    end

    def statement_start?(prev)
      prev.nil? || prev[0] == ";" || prev[0] == "{" || prev[0] == "}"
    end

    def terminal(type, value)
      case type
      when :ident
        KEYWORDS[value] || (NAMED_UNARY.include?(value) ? :NUNARY : :WORD)
      when :op
        OPS[value] || value
      else
        TYPES[type]
      end
    end

    def binop(val)
      [[:binop, val[1][0], val[0][0], val[2][0], val[1][1]], val[0][1]]
    end

    def as_list(expr, l)
      expr[0] == :range ? [:list, [expr], l] : expr
    end

    def list_items(expr)
      expr[0] == :list ? expr[1] : [expr]
    end

    # Parens only group, except when the inside is a list (empty, has a
    # comma) or a range, as descent's parse_paren decides.
    def paren(inner, l)
      return [:list, [inner], l] if inner[0] == :range
      inner
    end
  end
end

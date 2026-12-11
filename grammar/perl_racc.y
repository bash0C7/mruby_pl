# Racc grammar for the Perl subset. It must give the trees DescentParser
# gives (docs/parser-contract.md), so the shapes below follow
# lib/ppism/descent_parser.rb rather than perly.y.
#
# Values: a terminal is [value, line]. An expression nonterminal is
# [node, first_line], where first_line is the line of its first token.
# The pair is needed because descent stamps some nodes with a line that the
# child node does not carry: `(` of a grouping paren, or the first token of
# the right operand of `or` / `and`.
#
# Descent decides many things by peeking at the next token (is this word a
# call with arguments? is this `{` a block, a hash or a subscript?). A
# grammar with one token of lookahead cannot copy those peeks, so translate
# (in the footer) makes the same decisions and hands the grammar distinct
# terminals: WORD vs WORD_BARE, '{' vs HASH_LB vs HKEY_LB, and so on.
#
# Regenerate lib/ppism/racc_parser.rb with `picorake generate:racc`.

class Ppism::RaccParser < Ppism::RaccRuntime::Parser
  prechigh
    nonassoc ARROW '[' '('
    right POW
    right '!' '~' BACKSLASH UNARY
    left BIND
    left MULOP
    left '+' '-' '.'
    left SHIFTOP
    nonassoc NUNARY
    left RELOP ISA
    left EQOP
    left BITAND
    left BITOR
    left ANDAND
    left OROR DOR LXOR
    nonassoc DOTDOT
    right '?'
    right ASSIGN NOT_TERM
    left ','
    nonassoc LISTOP LOCAL RETURN_E
    right NOT
    left AND
    left OR XOR
  preclow

  token NUM STR DSTR SCALAR DSCALAR ARRAY HASH ARYLEN QW MATCH SUBST TRANS QR READLINE
        WORD WORD_BARE NUNARY NUNARY_BARE FUNC FATWORD CLASSWORD PKGNAME METHOD AMPCALL
        MY DECL LOCAL LOCAL_P SUB SUBDEF SUBNAME SIG_LP SIGVAR SIGDEF
        DO_S DO_BLOCK DOWHILE DOUNTIL EVAL TRY CATCH FINALLY PACKAGE USE_PARENT PRAGMA LABEL YADA
        RETURN LOOPCTL LOOPLABEL
        PRINT PRINT_P FH_WORD FH_SCALAR FH_LB BLOCKOP BLOCKOP_P SORTNAME
        HKEY_LB BAREKEY HASH_LB SLICE_LB DEREF_LB DEREF_NAME DOLLAR AT PCT ARYLEN_OP AMP DSTAR
        REFFUNC BACKSLASH ISA ISAWORD ARROW RPX
        IF UNLESS ELSIF ELSE WHILE UNTIL FOR
        AND OR XOR NOT ASSIGN EQOP RELOP MULOP SHIFTOP BITOR BITAND BIND
        ANDAND OROR DOR LXOR DOTDOT POW INC DEC
        DEFER CLASS CLASS_END CLASS_EOF FIELD FIELDDEF METHDEF ADJUST
        ASLICE_LB HSLICE_LB NOT_TERM RETURN_E LOOPCTL_E
rule
  program: body { result = [:block, val[0], 1] }

  # A simple statement needs `;` unless the block (or the input) ends right
  # after it; compound statements never need one.
  body: stmts
      | stmts simple_end { result = val[0] + [val[1]] }

  # `sub NAME;` declares and is dropped, as in descent.
  stmts: { result = [] }
       | stmts ';'
       | stmts full { result = val[1] ? val[0] + [val[1]] : val[0] }

  full: compound
      | simple ';' { result = val[0] }
      | LABEL full { result = [:label, val[0][0], val[1], val[0][1]] }

  simple_end: simple
            | LABEL simple_end { result = [:label, val[0][0], val[1], val[0][1]] }

  block: '{' body '}' { result = [:block, val[1], val[0][1]] }

  # ---- compound statements -------------------------------------------

  compound: IF cond block elsifs else_opt
              { result = [:if, [[val[1], val[2]]] + val[3], val[4], val[0][1]] }
          | UNLESS cond block elsifs else_opt
              { l = val[0][1]; result = [:if, [[[:not, val[1], l], val[2]]] + val[3], val[4], l] }
          | WHILE cond block { result = [:while, val[1], val[2], val[0][1]] }
          | WHILE '(' rp block { l = val[0][1]; result = [:while, [:num, 1, l], val[3], l] }
          | UNTIL cond block { l = val[0][1]; result = [:while, [:not, val[1], l], val[2], l] }
          | UNTIL '(' rp block { l = val[0][1]; result = [:while, [:not, [:num, 1, l], l], val[3], l] }
          | FOR MY myvar foreach_list block
              { l = val[0][1]; result = [:foreach, [val[1][0] == :our ? :our : :my, [val[2]], l], val[3], val[4], l] }
          | FOR MY '(' myvars rp foreach_list block
              { result = [:foreach, [:mylist, val[3], val[2][1]], val[5], val[6], val[0][1]] }
          | FOR SCALAR foreach_list block
              { result = [:foreach, [:sv, val[1][0], val[1][1]], val[2], val[3], val[0][1]] }
          | FOR '(' lexpr rp block
              { l = val[0][1]; result = [:foreach, [:sv, "_", l], as_list(val[2][0], l), val[4], l] }
          | FOR '(' opt_lexpr ';' opt_lexpr ';' opt_lexpr rp block
              { result = [:cfor, val[2], val[4], val[6], val[8], val[0][1]] }
          | SUBDEF SUBNAME subbody
              { l = val[0][1]; result = [:sub, val[1][0], sub_body(val[2], l), l] }
          | SUBDEF SUBNAME ';' { result = nil }
          | block { result = [:bare_block, val[0], val[0][2]] }
          | TRY block CATCH '(' SCALAR rp block
              { result = [:try, val[1], [:sv, val[4][0], val[4][1]], val[6], val[0][1]] }
          | TRY block CATCH '(' SCALAR rp block FINALLY block
              { result = [:try, val[1], [:sv, val[4][0], val[4][1]], val[6], val[8], val[0][1]] }
          | PACKAGE block { result = [:package_block, val[0][0], val[1], val[0][1]] }
          | USE_PARENT { result = [:use_parent, val[0][0], val[0][1]] }
          | PRAGMA { result = [:pragma, val[0][0][0], val[0][0][1], val[0][1]] }
          | DEFER block { result = [:defer, val[1], val[0][1]] }
          | ADJUST block { result = [:adjust, val[1], val[0][1]] }
          | METHDEF SUBNAME subbody
              { l = val[0][1]; result = [:method_def, val[1][0], sub_body(val[2], l), l] }
          # CLASS carries [name, statements from :isa(...)]. The statement form
          # runs to the next class / package or the end, where translate puts
          # CLASS_END (CLASS_EOF at the end, which needs no `;` before it).
          | CLASS block
              { name, pre = val[0][0]; b = val[1]; result = [:class, name, [:block, pre + b[1], b[2]], val[0][1]] }
          | CLASS ';' stmts CLASS_END
              { name, pre = val[0][0]; l = val[0][1]; result = [:class, name, [:block, pre + val[2], l], l] }
          | CLASS ';' body CLASS_EOF
              { name, pre = val[0][0]; l = val[0][1]; result = [:class, name, [:block, pre + val[2], l], l] }

  cond: '(' lexpr rp { result = val[1][0] }

  elsifs: { result = [] }
        | elsifs ELSIF cond block { result = val[0] + [[val[2], val[3]]] }

  else_opt: { result = nil }
          | ELSE block { result = val[1] }

  foreach_list: '(' rp { result = [:list, [], val[0][1]] }
              | '(' lexpr rp { result = as_list(val[1][0], val[0][1]) }

  opt_lexpr: { result = nil }
           | lexpr { result = val[0][0] }

  # A sub body is [signature or nil, block]; sub_body turns a signature
  # into the statements that unpack @_.
  subbody: block { result = [nil, val[0]] }
         | SIG_LP sigitems ')' block { result = [val[1], val[3]] }

  sigitems: { result = [] }
          | sigitems SIGVAR { result = val[0] + [[val[1][0], nil]] }
          | sigitems SIGVAR SIGDEF e { result = val[0] + [[val[1][0], val[3][0]]] }

  # ---- simple statements and their modifiers --------------------------

  # do BLOCK while COND, `...` and `package NAME;` end like a simple
  # statement but take no modifiers.
  simple: modsimple
        | DO_S block DOWHILE lexpr { result = [:do_while, val[1], val[3][0], val[0][1]] }
        | DO_S block DOUNTIL lexpr
            { l = val[0][1]; result = [:do_while, val[1], [:not, val[3][0], l], l] }
        | YADA { result = [:yada, val[0][1]] }
        | PACKAGE { result = [:package, val[0][0], val[0][1]] }
        | FIELD { v = val[0][0]; result = [:field, v[0], v[1], nil, val[0][1]] }
        | FIELD FIELDDEF e { v = val[0][0]; result = [:field, v[0], v[1], val[2][0], val[0][1]] }

  modsimple: base
           | modsimple IF lexpr
               { l = val[1][1]; result = [:if, [[val[2][0], [:block, [val[0]], l]]], nil, l] }
           | modsimple UNLESS lexpr
               { l = val[1][1]; result = [:if, [[[:not, val[2][0], l], [:block, [val[0]], l]]], nil, l] }
           | modsimple WHILE lexpr
               { l = val[1][1]; result = [:while, val[2][0], [:block, [val[0]], l], l] }
           | modsimple UNTIL lexpr
               { l = val[1][1]; result = [:while, [:not, val[2][0], l], [:block, [val[0]], l], l] }
           | modsimple FOR lexpr
               { l = val[1][1]; result = [:foreach, [:sv, "_", l], as_list(val[2][0], l), [:block, [val[0]], l], l] }

  base: RETURN { result = [:return, nil, val[0][1]] }
      | RETURN lexpr { result = [:return, val[1][0], val[0][1]] }
      | LOOPCTL { result = [val[0][0].to_sym, val[0][1]] }
      | LOOPCTL LOOPLABEL { result = [val[0][0].to_sym, val[1][0], val[0][1]] }
      | DO_S block { result = [:do_block, val[1], val[0][1]] }
      | lexpr { result = val[0][0] }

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
   | e DOR e { result = [[:or_d, val[0][0], val[2][0], val[1][1]], val[0][1]] }
   | e LXOR e { result = binop(val) }
   | e ANDAND e { result = [[:and, val[0][0], val[2][0], val[1][1]], val[0][1]] }
   | e BITOR e { result = binop(val) }
   | e BITAND e { result = binop(val) }
   | e EQOP e { result = binop(val) }
   | e RELOP e { result = binop(val) }
   | e ISA e { result = binop(val) }
   | e ISA ISAWORD
       { l = val[1][1]; result = [[:binop, "isa", val[0][0], [:str, val[2][0], l], l], val[0][1]] }
   | e SHIFTOP e { result = binop(val) }
   | e '+' e { result = binop(val) }
   | e '-' e { result = binop(val) }
   | e '.' e { result = binop(val) }
   | e MULOP e { result = binop(val) }
   | e BIND e { result = [[:bind, val[1][0], val[0][0], val[2][0], val[1][1]], val[0][1]] }
   # Descent stamps `**` with the base's first line, not the operator's.
   | e POW e { result = [[:binop, "**", val[0][0], val[2][0], val[0][1]], val[0][1]] }
   | '!' e { result = [[:not, val[1][0], val[0][1]], val[0][1]] }
   | '~' e { result = [[:unop, "~", val[1][0], val[0][1]], val[0][1]] }
   | '-' e =UNARY { result = [[:unop, "-", val[1][0], val[0][1]], val[0][1]] }
   | '+' e =UNARY { result = [val[1][0], val[0][1]] }
   | BACKSLASH e { result = [[:ref, val[1][0], val[0][1]], val[0][1]] }
   # `not` where a term is expected takes an assignment (`$x = not 1`);
   # at the start of an expression it is lexpr's NOT, as in descent.
   | NOT_TERM e =NOT_TERM { result = [[:not, val[1][0], val[0][1]], val[0][1]] }
   # return inside an expression takes a list, not an `or` chain.
   | RETURN_E =RETURN_E { result = [[:return, nil, val[0][1]], val[0][1]] }
   | RETURN_E comma =RETURN_E { result = [[:return, val[1][0], val[0][1]], val[0][1]] }
   | REFFUNC { l = val[0][1]; result = [[:ref, [:funcref, val[0][0], l], l], l] }
   # A named unary operator takes one argument at shift precedence
   # (`length $s > 3` compares the length), a list operator the rest of the
   # list. Whether a word takes an argument at all is decided by translate.
   | NUNARY e =NUNARY { result = [[:call, val[0][0], [val[1][0]], val[0][1]], val[0][1]] }
   | WORD comma =LISTOP { result = [[:call, val[0][0], list_items(val[1][0]), val[0][1]], val[0][1]] }
   | PRINT =LISTOP { result = print_call(val[0], nil, nil) }
   | PRINT comma =LISTOP { result = print_call(val[0], nil, val[1][0]) }
   | PRINT fh =LISTOP { result = print_call(val[0], val[1], nil) }
   | PRINT fh comma =LISTOP { result = print_call(val[0], val[1], val[2][0]) }
   | PRINT_P '(' rp { result = print_call(val[0], nil, nil) }
   | PRINT_P '(' lexpr rp { result = print_call(val[0], nil, val[2][0]) }
   | PRINT_P '(' fh rp { result = print_call(val[0], val[2], nil) }
   | PRINT_P '(' fh lexpr rp { result = print_call(val[0], val[2], val[3][0]) }
   | BLOCKOP =LISTOP { result = block_call(val[0], nil, nil) }
   | BLOCKOP comma =LISTOP { result = block_call(val[0], nil, val[1][0]) }
   | BLOCKOP fn =LISTOP { result = block_call(val[0], val[1], nil) }
   | BLOCKOP fn comma =LISTOP { result = block_call(val[0], val[1], val[2][0]) }
   | BLOCKOP_P '(' rp { result = block_call(val[0], nil, nil) }
   | BLOCKOP_P '(' lexpr rp { result = block_call(val[0], nil, val[2][0]) }
   | BLOCKOP_P '(' fn rp { result = block_call(val[0], val[2], nil) }
   | BLOCKOP_P '(' fn lexpr rp { result = block_call(val[0], val[2], val[3][0]) }
   | incdec

  # print's file handle: a word, a scalar before a term, or a block.
  fh: FH_WORD { result = val[0][0] }
    | FH_SCALAR { result = [:sv, val[0][0], val[0][1]] }
    | FH_LB lexpr '}' { result = val[1][0] }

  # The function of map/grep/sort: a block (maybe followed by a comma) or,
  # for sort, a sub name. map/grep EXPR, LIST is sorted out in block_call.
  fn: block =LISTOP { result = [:block_fn, val[0], val[0][2]] }
    | block ',' { result = [:block_fn, val[0], val[0][2]] }
    | SORTNAME { result = [:funcref, val[0][0], val[0][1]] }

  incdec: INC incdec { result = [[:unop, "++", val[1][0], val[0][1]], val[0][1]] }
        | DEC incdec { result = [[:unop, "--", val[1][0], val[0][1]], val[0][1]] }
        | term
        | term INC { result = [[:postfix, "++", val[0][0], val[0][1]], val[0][1]] }
        | term DEC { result = [[:postfix, "--", val[0][0], val[0][1]], val[0][1]] }

  # A term and the arrows after it. Descent stamps each arrow with the line
  # of the `->` (or of the `[` / `{` when the arrow is left out).
  term: primary
      | subscr =LOCAL
      | term ARROW '(' rp { result = [[:call_ref, val[0][0], [], val[1][1]], val[0][1]] }
      | term ARROW '(' lexpr rp
          { result = [[:call_ref, val[0][0], list_items(val[3][0]), val[1][1]], val[0][1]] }
      | term ARROW ASLICE_LB lexpr ']'
          { l = val[1][1]; result = [[:aslice_ref, val[0][0], as_index_list(val[3][0], l), l], val[0][1]] }
      | term ARROW HSLICE_LB lexpr '}'
          { l = val[1][1]; result = [[:hslice_ref, val[0][0], as_index_list(val[3][0], l), l], val[0][1]] }
      | term ARROW DSTAR { result = [[:deref, val[2][0], val[0][0], val[1][1]], val[0][1]] }
      | term ARROW METHOD =LOCAL { result = [[:method, val[0][0], val[2][0], [], val[1][1]], val[0][1]] }
      | term ARROW METHOD '(' rp
          { result = [[:method, val[0][0], val[2][0], [], val[1][1]], val[0][1]] }
      | term ARROW METHOD '(' lexpr rp
          { result = [[:method, val[0][0], val[2][0], list_items(val[4][0]), val[1][1]], val[0][1]] }

  # Subscripts: only after one of these may the arrow be left out.
  subscr: SCALAR '[' lexpr ']' { result = [[:elem, val[0][0], val[2][0], val[0][1]], val[0][1]] }
        | SCALAR HKEY_LB hkey '}' { result = [[:helem, val[0][0], val[2], val[0][1]], val[0][1]] }
        | DOLLAR deref_target '[' lexpr ']'
            { result = [[:index, val[1], val[3][0], val[0][1]], val[0][1]] }
        | DOLLAR deref_target HKEY_LB hkey '}'
            { result = [[:hindex, val[1], val[3], val[0][1]], val[0][1]] }
        | term ARROW '[' lexpr ']' { result = [[:index, val[0][0], val[3][0], val[1][1]], val[0][1]] }
        | term ARROW HKEY_LB hkey '}' { result = [[:hindex, val[0][0], val[3], val[1][1]], val[0][1]] }
        | subscr '[' lexpr ']' { result = [[:index, val[0][0], val[2][0], val[1][1]], val[0][1]] }
        | subscr HKEY_LB hkey '}' { result = [[:hindex, val[0][0], val[2], val[1][1]], val[0][1]] }

  hkey: BAREKEY { result = [:str, val[0][0], val[0][1]] }
      | lexpr { result = val[0][0] }

  deref_target: DSCALAR { result = [:sv, val[0][0], val[0][1]] }
              | DEREF_LB lexpr '}' { result = val[1][0] }

  sigil: AT | PCT | ARYLEN_OP

  primary: NUM { result = [[:num, val[0][0], val[0][1]], val[0][1]] }
         | STR { result = [[:str, val[0][0], val[0][1]], val[0][1]] }
         | DSTR { result = [Ppism::Interpolation.parse(val[0][0], val[0][1]), val[0][1]] }
         | SCALAR =LOCAL { result = [[:sv, val[0][0], val[0][1]], val[0][1]] }
         | ARRAY =LOCAL { result = [[:av, val[0][0], val[0][1]], val[0][1]] }
         | HASH =LOCAL { result = [[:hv, val[0][0], val[0][1]], val[0][1]] }
         | HASH SLICE_LB lexpr '}'
             { l = val[0][1]; result = [[:kvslice, val[0][0], as_index_list(val[2][0], l), l], l] }
         | HASH '[' lexpr ']'
             { l = val[0][1]; result = [[:kvslice_index, val[0][0], as_index_list(val[2][0], l), l], l] }
         | ARYLEN { result = [[:arylen, val[0][0], val[0][1]], val[0][1]] }
         | QW { l = val[0][1]; result = [[:list, val[0][0].map { |w| [:str, w, l] }, l], l] }
         | MATCH { result = [match_node(:match, val[0]), val[0][1]] }
         | QR { result = [match_node(:qr, val[0]), val[0][1]] }
         | SUBST { result = [subst_node(val[0]), val[0][1]] }
         | TRANS { v, l = val[0]; result = [[:trans, v[0], v[1], v[2], l], l] }
         | READLINE { result = [readline_node(val[0]), val[0][1]] }
         | ARRAY '[' lexpr ']'
             { l = val[0][1]; result = [[:slice, val[0][0], as_index_list(val[2][0], l), l], l] }
         | ARRAY HKEY_LB hkey '}'
             { l = val[0][1]; result = [[:hslice, val[0][0], as_index_list(val[2], l), l], l] }
         # Parens group, except that an empty one, one with a comma, a
         # range, or one before `x` (RPX) is a list, as in parse_paren.
         | '(' ')' =LOCAL { result = [[:list, [], val[0][1]], val[0][1]] }
         | '(' RPX { result = [[:list, [], val[0][1]], val[0][1]] }
         | '(' lexpr ')' =LOCAL { result = [paren(val[1][0], val[0][1], false), val[0][1]] }
         | '(' lexpr RPX { result = [paren(val[1][0], val[0][1], true), val[0][1]] }
         | '(' ')' '[' lexpr ']'
             { l = val[0][1]; result = [[:lslice, [:list, [], l], as_index_list(val[3][0], l), l], l] }
         | '(' lexpr ')' '[' lexpr ']'
             { l = val[0][1]; result = [[:lslice, as_index_list(val[1][0], l), as_index_list(val[4][0], l), l], l] }
         | '[' ']' { result = [[:anon_array, [], val[0][1]], val[0][1]] }
         | '[' lexpr ']' { result = [[:anon_array, list_items(val[1][0]), val[0][1]], val[0][1]] }
         | HASH_LB '}' { result = [[:anon_hash, [], val[0][1]], val[0][1]] }
         | HASH_LB lexpr '}' { result = [[:anon_hash, list_items(val[1][0]), val[0][1]], val[0][1]] }
         | DOLLAR deref_target =LOCAL { result = [[:deref, "$", val[1], val[0][1]], val[0][1]] }
         | DOLLAR DEREF_NAME { result = [[:sv, val[1][0], val[0][1]], val[0][1]] }
         | sigil deref_target { result = [[:deref, val[0][0], val[1], val[0][1]], val[0][1]] }
         # @{name} %{name} $#{name} are the plain variables, as ${name} is.
         | sigil DEREF_NAME { l = val[0][1]; result = [[SIGIL_NODES[val[0][0]], val[1][0], l], l] }
         | AMPCALL =LOCAL { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         | AMPCALL '(' rp { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         | AMPCALL '(' lexpr rp { result = [[:call, val[0][0], list_items(val[2][0]), val[0][1]], val[0][1]] }
         | AMP amp_target =LOCAL { result = [[:call_ref, val[1], [], val[0][1]], val[0][1]] }
         | AMP amp_target '(' rp { result = [[:call_ref, val[1], [], val[0][1]], val[0][1]] }
         | AMP amp_target '(' lexpr rp
             { result = [[:call_ref, val[1], list_items(val[3][0]), val[0][1]], val[0][1]] }
         | FATWORD { result = [[:str, val[0][0], val[0][1]], val[0][1]] }
         | CLASSWORD { result = [[:str, val[0][0], val[0][1]], val[0][1]] }
         | PKGNAME { result = [[:package_name, val[0][1]], val[0][1]] }
         | FUNC '(' rp { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         | FUNC '(' lexpr rp { result = [[:call, val[0][0], list_items(val[2][0]), val[0][1]], val[0][1]] }
         | NUNARY_BARE { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         | WORD_BARE { result = [[:call, val[0][0], [], val[0][1]], val[0][1]] }
         # Descent stamps a declaration with the line of the token after
         # the keyword. `my ($x)` assigns a list and `my $x` a scalar, so
         # only `my` has two node types.
         | MY myvar { result = [[:my, [val[1]], val[1][2]], val[0][1]] }
         | MY '(' myvars rp { result = [[:mylist, val[2], val[1][1]], val[0][1]] }
         | DECL myvar { result = [[val[0][0], [val[1]], val[1][2]], val[0][1]] }
         | DECL '(' myvars rp { result = [[val[0][0], val[2], val[1][1]], val[0][1]] }
         | LOCAL term =LOCAL { result = [[:local, [val[1][0]], val[1][1]], val[0][1]] }
         | LOCAL_P '(' locals rp { result = [[:local, val[2], val[1][1]], val[0][1]] }
         | SUB subbody { l = val[0][1]; result = [[:anon_sub, sub_body(val[1], l), l], l] }
         | DO_BLOCK block { result = [[:do_block, val[1], val[0][1]], val[0][1]] }
         | LOOPCTL_E { result = [[val[0][0].to_sym, val[0][1]], val[0][1]] }
         | LOOPCTL_E LOOPLABEL { result = [[val[0][0].to_sym, val[1][0], val[0][1]], val[0][1]] }
         | EVAL block { result = [[:eval_block, val[1], val[0][1]], val[0][1]] }

  amp_target: deref_target
            | DEREF_NAME { result = [:ident_name, val[0][0]] }

  # Descent lets the commas between `my (...)` variables be left out.
  myvars: { result = [] }
        | myvars myvar { result = val[0] + [val[1]] }
        | myvars myvar ',' { result = val[0] + [val[1]] }

  myvar: SCALAR { result = [:sv, val[0][0], val[0][1]] }
       | ARRAY { result = [:av, val[0][0], val[0][1]] }
       | HASH { result = [:hv, val[0][0], val[0][1]] }

  # Descent lets the commas between `local (...)` items be left out, so a
  # term may follow a term there. Where the next token could go on with the
  # term (`$a[0]`, `&f(1)`), descent goes on: the rules marked =LOCAL lose
  # to '[' and '('.
  locals: { result = [] }
        | locals term { result = val[0] + [val[1][0]] }
        | locals term ',' { result = val[0] + [val[1][0]] }

  rp: ')' | RPX
end

---- footer

module Ppism
  class RaccParser
    KEYWORDS = {
      "if" => :IF, "unless" => :UNLESS, "elsif" => :ELSIF, "else" => :ELSE,
      "while" => :WHILE, "until" => :UNTIL, "for" => :FOR, "foreach" => :FOR,
      "and" => :AND, "or" => :OR, "xor" => :XOR, "not" => :NOT,
    }
    OP_WORDS = {
      "x" => :MULOP, "eq" => :EQOP, "ne" => :EQOP, "cmp" => :EQOP,
      "lt" => :RELOP, "gt" => :RELOP, "le" => :RELOP, "ge" => :RELOP, "isa" => :ISA,
    }
    OPS = {
      "==" => :EQOP, "!=" => :EQOP, "<=>" => :EQOP,
      "<" => :RELOP, ">" => :RELOP, "<=" => :RELOP, ">=" => :RELOP,
      "*" => :MULOP, "/" => :MULOP, "<<" => :SHIFTOP, ">>" => :SHIFTOP,
      "&&" => :ANDAND, "||" => :OROR, "//" => :DOR, "^^" => :LXOR, "|" => :BITOR, "^" => :BITOR,
      ".." => :DOTDOT, "..." => :DOTDOT, "**" => :POW, "++" => :INC, "--" => :DEC,
      "=~" => :BIND, "!~" => :BIND, "->" => :ARROW, "=>" => ",", "\\" => :BACKSLASH,
      "$" => :DOLLAR, "@" => :AT, "$#" => :ARYLEN_OP,
    }
    TYPES = { num: :NUM, str: :STR, dstr: :DSTR, scalar: :SCALAR, array: :ARRAY,
              hash: :HASH, arylen: :ARYLEN, qw: :QW, match: :MATCH, subst: :SUBST,
              trans: :TRANS, qr: :QR, readline: :READLINE }
    # The operators after which descent's binop_after_word? ends a bare call.
    BINOP_AFTER_WORD = ["==", "!=", "<", ">", "<=", ">=", "<=>", "+", "*", "/", ".", "||", "&&", "//",
                        "?", "=~", "x", "**", "|", "^", ">>", "<<"]
    # Terminals after which descent is looking for an operator, not a term:
    # there `x` / `eq` are operators and `%` / `&` are binary.
    VALUE_ENDS = [:NUM, :STR, :DSTR, :SCALAR, :DSCALAR, :ARRAY, :HASH, :ARYLEN, :QW, :MATCH,
                  :SUBST, :TRANS, :QR, :READLINE, ")", :RPX, "]", :METHOD, :PKGNAME, :AMPCALL,
                  :DEREF_NAME, :DSTAR, :NUNARY_BARE, :WORD_BARE, :ISAWORD, :FATWORD, :CLASSWORD]
    # After these the `{` opens a block, whose kind @pending says.
    BLOCK_AFTER = [")", :ELSE, :DO_S, :DO_BLOCK, :EVAL, :SUB, :SUBNAME, :TRY, :FINALLY, :PACKAGE,
                   :DEFER, :ADJUST, :CLASS]
    # Where descent calls parse_expr: a `not` there is lexpr's (it takes
    # the whole `and` chain); anywhere else it is a term taking an assignment.
    EXPR_START = ["(", "[", ";", :HKEY_LB, :HASH_LB, :SLICE_LB, :DEREF_LB, :FH_LB, :ASLICE_LB,
                  :HSLICE_LB, :AND, :OR, :XOR, :NOT, :IF, :UNLESS, :WHILE, :UNTIL, :FOR, :ELSIF,
                  :RETURN, :DOWHILE, :DOUNTIL]
    SIGIL_NODES = { "$" => :sv, "@" => :av, "%" => :hv, "$#" => :arylen }
    # Brace kinds that close a value (`$h{a}{b}`, `${$r}{k}`, `do {} x 2`).
    VALUE_BRACES = [:hkey, :hash, :slice, :deref, :expr]
    TERM_START = [:num, :str, :dstr, :scalar, :array, :hash, :qw]
    BLOCK_LIST_OPS = ["map", "grep", "sort"]
    BLOCK_ONLY_OPS = ["first", "any", "all", "none", "reduce"]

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

    # ---- translate: lexer tokens to terminals ---------------------------
    #
    # Lexer tokens become [terminal, [value, line]]. translate walks them
    # once, keeping the state descent keeps on its call stack: whether a
    # statement starts here (@stmt), whether the previous token ended a
    # value (@value), what each open `{` is (@braces), and whether we are
    # inside a sub signature (@sig_depth).
    def translate(tokens)
      @toks = tokens
      @i = 0
      @out = []
      @braces = []
      @depth = 0
      @sig_depth = nil
      @sig_mode = nil
      @brackets = 0
      @sig_nest = nil
      @pending = nil
      @stmt = true
      @value = false
      @closed = nil
      @class_depth = nil
      loop do
        t = tok(0)
        class_end(t) if @class_depth
        if t[0] == :eof
          @out << [false, [nil, t[2]]]
          break
        end
        next if @sig_depth == @depth && @sig_nest == nest && signature_token(t)
        next if @stmt && statement_token(t)
        case t[0]
        when :ident then word_token(t)
        when :op then op_token(t)
        else
          emit(TYPES[t[0]], t[1], t[2])
          @i += 1
        end
      end
      @out
    end

    # `class NAME;` takes the statements up to the next class / package
    # statement or the end of input, as descent's parse_class does.
    def class_end(t)
      at_eof = t[0] == :eof
      return unless (@stmt || at_eof) && @braces.size == @class_depth
      return unless at_eof || (t[0] == :ident && (t[1] == "class" || t[1] == "package"))
      emit(at_eof ? :CLASS_EOF : :CLASS_END, nil, t[2])
      @stmt = true
      @class_depth = nil
    end

    def tok(n)
      @toks[@i + n] || @toks[-1]
    end

    def op_at?(n, v)
      t = tok(n)
      t[0] == :op && t[1] == v
    end

    def prev_term(n = 1)
      t = @out[-n]
      t ? t[0] : nil
    end

    def emit(term, value, line)
      @out << [term, [value, line]]
      @stmt = false
      @closed = nil
      @value = VALUE_ENDS.include?(term) unless term == :INC || term == :DEC
    end

    def list_end?(t)
      return true if t[0] == :eof
      return true if t[0] == :op && (t[1] == ";" || t[1] == ")" || t[1] == "}" || t[1] == "]" || t[1] == ":")
      t[0] == :ident && (DescentParser::STMT_MODIFIERS.include?(t[1]) || DescentParser::LOW_OPS.include?(t[1]))
    end

    def binop_after_word?(n)
      t = tok(n)
      return false unless t[0] == :op
      BINOP_AFTER_WORD.include?(t[1]) || (t[1] == "-" && tok(n + 1)[0] != :num && tok(n + 1)[0] != :scalar)
    end

    def upper_word?(w)
      return false if w.empty?
      w.each_char { |c| return false unless (c >= "A" && c <= "Z") || c == "_" }
      true
    end

    # Inside `sub f (...)`, outside any default value: variables are the
    # parameters, `=` / `//=` start a default, everything else (commas, the
    # sigils of a prototype) is dropped, as parse_sub_body drops it.
    def signature_token(t)
      return false if @sig_mode == :listop
      if @sig_mode == :default
        # A list operator without parentheses takes the commas after it, as
        # in descent; the default then runs to the closing parenthesis.
        if t[0] == :ident && DescentParser::LIST_OPS.include?(t[1]) && !op_at?(1, "(")
          @sig_mode = :listop
        end
        return false unless t[0] == :op && t[1] == ","
        @sig_mode = :param
        @i += 1
        return true
      end
      return false if t[0] == :op && t[1] == ")"
      if (t[0] == :scalar || t[0] == :array || t[0] == :hash) && sig_name?(t[1])
        emit(:SIGVAR, [t[0], t[1]], t[2])
      elsif t[0] == :op && (t[1] == "=" || t[1] == "//=")
        emit(:SIGDEF, t[1], t[2])
        @sig_mode = :default
      end
      @i += 1
      true
    end

    # $; of a prototype like ($;$) is a special variable, not a parameter.
    def sig_name?(name)
      c = name[0]
      c == "_" || (c >= "a" && c <= "z") || (c >= "A" && c <= "Z")
    end

    # What descent's parse_statement and parse_simple_statement decide
    # before they parse an expression.
    def statement_token(t)
      v = t[1]
      l = t[2]
      if t[0] == :op
        return false unless v == "..."
        emit(:YADA, v, l)
        @i += 1
        return true
      end
      return false unless t[0] == :ident
      nxt = tok(1)
      if nxt[0] == :op && nxt[1] == ":" && !DescentParser::BUILTIN_WORDS.include?(v)
        emit(:LABEL, v, l)
        @stmt = true
        @i += 2
        return true
      end
      if DescentParser::DECLARATORS.include?(v) && nxt[0] == :ident && nxt[1] == "sub" && tok(2)[0] == :ident
        # my sub f {} is just a sub.
        @i += 1
        v = "sub"
        l = nxt[2]
        nxt = tok(1)
      end
      case v
      when "if", "unless", "while", "until", "for", "foreach"
        emit(KEYWORDS[v], v, l)
        @pending = :stmt
      when "defer", "ADJUST"
        return false unless op_at?(1, "{")
        emit(v == "defer" ? :DEFER : :ADJUST, v, l)
        @pending = :stmt
      when "method"
        return false unless nxt[0] == :ident
        emit(:METHDEF, v, l)
        emit(:SUBNAME, nxt[1], nxt[2])
        @pending = :stmt
        @i += 1
      when "class" then return nxt[0] == :ident ? class_token(nxt, l) : false
      when "field"
        return false unless nxt[0] == :scalar || nxt[0] == :array || nxt[0] == :hash
        return field_token(nxt, l)
      when "sub"
        return false unless nxt[0] == :ident
        emit(:SUBDEF, v, l)
        emit(:SUBNAME, nxt[1], nxt[2])
        @pending = :stmt
        @i += 1
      when "use", "no" then skip_use(l)
      when "package" then return package_token(l)
      when "try", "do"
        return false unless op_at?(1, "{")
        emit(v == "try" ? :TRY : :DO_S, v, l)
        @pending = v == "try" ? :try : :do
      when "return"
        emit(:RETURN, v, l)
      when "last", "next", "redo"
        emit(:LOOPCTL, v, l)
        if nxt[0] == :ident && !list_end?(nxt)
          emit(:LOOPLABEL, nxt[1], nxt[2])
          @i += 1
        end
      else
        return false
      end
      @i += 1
      true
    end

    # use / no change nothing in the subset and leave no tokens, except
    # use parent / use base, which set @ISA.
    def skip_use(l)
      if tok(1)[0] == :ident && tok(1)[1] == "integer"
        emit(:PRAGMA, ["integer", tok(0)[1] == "use"], l)
        @i += 1
        return
      end
      parent = tok(1)[0] == :ident && (tok(1)[1] == "parent" || tok(1)[1] == "base")
      @i += 1
      names = []
      until tok(0)[0] == :eof || op_at?(0, ";")
        t = tok(0)
        if (t[0] == :str || (t[0] == :dstr && !t[1].match?(/[$@]/))) && !t[1].start_with?("-")
          names << t[1]
        elsif t[0] == :qw
          t[1].each { |w| names << w unless w.start_with?("-") }
        end
        @i += 1
      end
      @i -= 1 unless op_at?(0, ";")
      if parent
        emit(:USE_PARENT, names, l)
        @stmt = true
      end
    end

    # class NAME [VERSION] [:attr[(...)]]...: :isa(P) becomes use_parent.
    def class_token(nxt, l)
      @i += 2
      @i += 1 while tok(0)[0] == :num || tok(0)[0] == :str
      pre = []
      while op_at?(0, ":")
        attr = tok(1)[1]
        @i += 2
        next unless op_at?(0, "(")
        unless op_at?(2, ")")
          emit(:BAD, tok(1)[1], tok(1)[2])
          return true
        end
        pre << [:use_parent, [tok(1)[1]], l] if attr == "isa"
        @i += 3
      end
      emit(:CLASS, [nxt[1], pre], l)
      @pending = :stmt
      @class_depth = @braces.size unless op_at?(0, "{")
      true
    end

    # field $x :attr :attr(...) [= EXPR]
    def field_token(nxt, l)
      var = [nxt[0] == :scalar ? :sv : (nxt[0] == :array ? :av : :hv), nxt[1], nxt[2]]
      @i += 2
      attrs = []
      while op_at?(0, ":")
        attrs << tok(1)[1]
        @i += 2
        next unless op_at?(0, "(")
        @i += 1 until op_at?(0, ")") || tok(0)[0] == :eof
        @i += 1
      end
      emit(:FIELD, [var, attrs], l)
      if op_at?(0, "=") || op_at?(0, "//=") || op_at?(0, "||=")
        emit(:FIELDDEF, tok(0)[1], tok(0)[2])
        @i += 1
      end
      true
    end

    def package_token(l)
      nxt = tok(1)
      unless nxt[0] == :ident
        emit(:BAD, nxt[1], nxt[2])
        @i += 1
        return true
      end
      @i += 2
      @i += 1 while tok(0)[0] == :num || tok(0)[0] == :str
      emit(:PACKAGE, nxt[1], l)
      @pending = :stmt
      true
    end

    # The choices of descent's parse_word, in its order.
    def word_token(t)
      v = t[1]
      l = t[2]
      @i += 1
      if @value && OP_WORDS[v]
        emit(OP_WORDS[v], v, l)
        if v == "isa" && tok(0)[0] == :ident
          emit(:ISAWORD, tok(0)[1], l)
          @i += 1
        end
        return
      end
      if v == "not"
        return emit(@stmt || EXPR_START.include?(prev_term) ? :NOT : :NOT_TERM, v, l)
      end
      if KEYWORDS[v]
        emit(KEYWORDS[v], v, l)
        @pending = :stmt if v == "else" || v == "elsif"
        return
      end
      return emit(:FATWORD, v, l) if op_at?(0, "=>")
      case v
      when "my" then return emit(:MY, v, l)
      when "our", "state"
        # `for our $x (...)` is `for my $x (...)` in descent.
        return emit(prev_term == :FOR ? :MY : :DECL, v.to_sym, l)
      when "local" then return emit(op_at?(0, "(") ? :LOCAL_P : :LOCAL, v, l)
      when "sub"
        @pending = :expr
        return emit(:SUB, v, l)
      when "do", "eval"
        if op_at?(0, "{")
          @pending = :expr
          return emit(v == "do" ? :DO_BLOCK : :EVAL, v, l)
        end
      when "print", "say", "printf" then return print_token(v, l)
      when "__PACKAGE__" then return emit(:PKGNAME, v, l)
      when "__SUB__" then return emit(:WORD_BARE, v, l)
      # $x or return 0, $x and last: control words inside an expression.
      when "return" then return emit(:RETURN_E, v, l)
      when "last", "next", "redo"
        emit(:LOOPCTL_E, v, l)
        if tok(0)[0] == :ident && !list_end?(tok(0))
          emit(:LOOPLABEL, tok(0)[1], tok(0)[2])
          @i += 1
        end
        return
      end
      if BLOCK_LIST_OPS.include?(v) || (BLOCK_ONLY_OPS.include?(v) && op_at?(0, "{"))
        return block_op_token(v, l)
      end
      return emit(:CLASSWORD, v, l) if op_at?(0, "->") && !DescentParser::BUILTIN_WORDS.include?(v)
      return emit(:FUNC, v, l) if op_at?(0, "(")
      nxt = tok(0)
      if DescentParser::NAMED_UNARY.include?(v)
        bare = list_end?(nxt) || op_at?(0, ",") || op_at?(0, "=") || op_at?(0, "?") || binop_after_word?(0)
        return emit(bare ? :NUNARY_BARE : :NUNARY, v, l)
      end
      bare = list_end?(nxt) || op_at?(0, "=") || op_at?(0, ",") || binop_after_word?(0)
      emit(bare ? :WORD_BARE : :WORD, v, l)
    end

    # print [(] [HANDLE] LIST: the handle is a word, a scalar right before
    # a term, or a block, as descent's parse_print sees it.
    def print_token(v, l)
      paren = op_at?(0, "(")
      emit(paren ? :PRINT_P : :PRINT, v, l)
      if paren
        open_paren("(", tok(0)[2])
        @i += 1
      end
      t = tok(0)
      if t[0] == :ident && (DescentParser::FILEHANDLES.include?(t[1]) || upper_word?(t[1])) &&
         !op_at?(1, "(") && !op_at?(1, ",") && !op_at?(1, "->") && !op_at?(1, ";")
        emit(:FH_WORD, t[1], t[2])
        @i += 1
      elsif op_at?(0, "{")
        emit(:FH_LB, "{", t[2])
        @braces << :fh
        @i += 1
      elsif t[0] == :scalar && TERM_START.include?(tok(1)[0])
        emit(:FH_SCALAR, t[1], t[2])
        @i += 1
      end
    end

    # map/grep/sort [(] {BLOCK} | sort SUBNAME: the block brace and the sub
    # name are decided here, as descent's parse_block_list_op decides them.
    def block_op_token(v, l)
      paren = op_at?(0, "(")
      emit(paren ? :BLOCKOP_P : :BLOCKOP, v, l)
      if paren
        open_paren("(", tok(0)[2])
        @i += 1
      end
      t = tok(0)
      if op_at?(0, "{")
        open_brace("{", t[2], :blockop)
        @stmt = true
        @i += 1
      elsif v == "sort" && t[0] == :ident && !DescentParser::BUILTIN_WORDS.include?(t[1]) &&
            !op_at?(1, "->") && !op_at?(1, ",")
        emit(:SORTNAME, t[1], t[2])
        @i += 1
      end
    end

    # Brackets and braces opened so far, so that a comma inside [...] or a
    # block within a signature default is not taken for the signature's own.
    def nest = @braces.size + @brackets

    def open_paren(term, line)
      emit(term, "(", line)
      @depth += 1
    end

    def open_brace(term, line, kind)
      emit(term, "{", line)
      @braces << kind
    end

    def op_token(t)
      v = t[1]
      l = t[2]
      @i += 1
      @brackets += 1 if v == "["
      @brackets -= 1 if v == "]"
      case v
      when "{" then left_brace(l)
      when "}" then right_brace(l)
      when "("
        if prev_term == :SUB || prev_term == :SUBNAME
          open_paren(:SIG_LP, l)
          @sig_depth = @depth
          @sig_nest = nest
          @sig_mode = :param
        else
          open_paren("(", l)
        end
      when ")"
        if @sig_depth == @depth
          @sig_depth = nil
          emit(")", v, l)
        else
          x = tok(0)[0] == :ident && tok(0)[1] == "x"
          emit(x ? :RPX : ")", v, l)
        end
        @depth -= 1
      when ";"
        emit(";", v, l)
        @stmt = true
        @pending = nil
      when "&"
        return emit(:BITAND, v, l) if @value
        if tok(0)[0] == :ident
          emit(:AMPCALL, tok(0)[1], l)
          @i += 1
        else
          sigil(:AMP, v, l)
        end
      when "%"
        @value ? emit(:MULOP, v, l) : sigil(:PCT, v, l)
      when "$", "@", "$#"
        sigil(OPS[v], v, l)
      when "\\"
        if op_at?(0, "&")
          emit(:REFFUNC, tok(1)[1], l)
          @i += 2
        else
          emit(:BACKSLASH, v, l)
        end
      when "->"
        emit(:ARROW, v, l)
        if op_at?(0, "@") && (op_at?(1, "[") || op_at?(1, "{"))
          if op_at?(1, "[")
            emit(:ASLICE_LB, "@[", tok(1)[2])
          else
            open_brace(:HSLICE_LB, tok(1)[2], :slice)
          end
          @i += 2
        elsif tok(0)[0] == :ident
          emit(:METHOD, tok(0)[1], tok(0)[2])
          @i += 1
        end
      when "@*", "%*", "$*"
        emit(:DSTAR, v[0, 1], l)
      else
        term = OPS[v] || (DescentParser::ASSIGN_OPS.include?(v) ? :ASSIGN : v)
        emit(term, v, l)
      end
    end

    # A deref sigil: then $name, {name} or { EXPR }.
    def sigil(term, v, l)
      emit(term, v, l)
      t = tok(0)
      if t[0] == :scalar
        emit(:DSCALAR, t[1], t[2])
        @i += 1
      elsif op_at?(0, "{")
        if tok(1)[0] == :ident && op_at?(2, "}")
          emit(:DEREF_NAME, tok(1)[1], tok(1)[2])
          @i += 3
        else
          open_brace(:DEREF_LB, t[2], :deref)
          @i += 1
        end
      end
    end

    # `{` is a block where a statement starts or after the words and the `)`
    # that take one, a subscript after a variable or a subscript, a slice
    # after an array, and an anonymous hash anywhere else.
    def left_brace(l)
      prev = prev_term
      if @stmt || BLOCK_AFTER.include?(prev)
        kind = @pending || :stmt
        @pending = nil
        open_brace("{", l, kind)
        @stmt = true
      elsif prev == :ARROW || prev == :SCALAR || prev == :DSCALAR || prev == :ARRAY || prev == "]" ||
            (prev == "}" && VALUE_BRACES.include?(@closed))
        open_brace(:HKEY_LB, l, :hkey)
        bare_key(l)
      elsif prev == :HASH
        open_brace(:SLICE_LB, l, :slice)
      else
        open_brace(:HASH_LB, l, :hash)
      end
    end

    # {word} and {-word} are strings, as in descent's parse_hash_key.
    def bare_key(l)
      if tok(0)[0] == :ident && op_at?(1, "}")
        emit(:BAREKEY, tok(0)[1], l)
        @i += 1
      elsif op_at?(0, "-") && tok(1)[0] == :ident && op_at?(2, "}")
        emit(:BAREKEY, "-" + tok(1)[1], l)
        @i += 2
      end
    end

    def right_brace(l)
      kind = @braces.pop
      emit("}", "}", l)
      nxt = tok(0)
      case kind
      when :hkey, :hash, :slice, :deref, :expr
        @value = true
        @closed = kind
      when :fh, :blockop
        @value = false
      when :do
        if nxt[0] == :ident && (nxt[1] == "while" || nxt[1] == "until")
          emit(nxt[1] == "while" ? :DOWHILE : :DOUNTIL, nxt[1], nxt[2])
          @i += 1
        else
          @value = true
        end
      when :try
        if nxt[0] == :ident && nxt[1] == "catch"
          emit(:CATCH, nxt[1], nxt[2])
          @pending = :catch
          @i += 1
        end
      when :catch
        if nxt[0] == :ident && nxt[1] == "finally"
          emit(:FINALLY, nxt[1], nxt[2])
          @pending = :stmt
          @i += 1
        else
          @stmt = true
        end
      else
        @stmt = true
      end
    end

    # ---- tree helpers ---------------------------------------------------

    def binop(val)
      [[:binop, val[1][0], val[0][0], val[2][0], val[1][1]], val[0][1]]
    end

    def as_list(expr, l)
      expr[0] == :range ? [:list, [expr], l] : expr
    end

    def as_index_list(expr, l)
      expr[0] == :list ? expr : [:list, [expr], l]
    end

    def list_items(expr)
      expr[0] == :list ? expr[1] : [expr]
    end

    # Parens only group, except when the inside is a list (empty, has a
    # comma), a range, or is repeated with x, as descent's parse_paren decides.
    def paren(inner, l, before_x)
      return inner if inner[0] == :list
      return [:list, [inner], l] if inner[0] == :range || before_x
      inner
    end

    def match_node(type, tok)
      v, l = tok
      [type, Interpolation.parse(v[0], l, regex: true), v[1], l]
    end

    def subst_node(tok)
      v, l = tok
      pat, repl, flags = v
      repl_node = flags.include?("e") ? [:code, Interpolation.parse_code(repl, l), l] : Interpolation.parse(repl, l)
      [:subst, Interpolation.parse(pat, l, regex: true), repl_node, flags, l]
    end

    def readline_node(tok)
      name, l = tok
      name.start_with?("$") ? [:readline, [:sv, name[1..-1], l], l] : [:readline, name, l]
    end

    # print/say/printf: the handle, when there is one, is the first argument.
    def print_call(tok, fh, args_node)
      name, l = tok
      args = args_node ? list_items(args_node) : []
      args = [[:fh, fh, l]] + args if fh
      [[:call, name, args, l], l]
    end

    # map/grep/sort/first/...: the function is the first argument. Without a
    # block, map/grep take their first argument as the block's expression.
    def block_call(tok, fn, rest_node)
      name, l = tok
      rest = rest_node ? list_items(rest_node) : []
      if fn.nil? && name != "sort"
        first = rest.shift
        raise ParseError.new("#{name} needs an expression", l) unless first
        fn = [:block_fn, [:block, [first], first[-1]], first[-1]]
      end
      [[:call, name, fn ? [fn] + rest : rest, l], l]
    end

    # A signature becomes `my (...) = @_;` and one `if (@_ < n) { ... }`
    # per default, stamped with the line of `sub`, as parse_sub_body does.
    def sub_body(body, l)
      sig, block = body
      return block unless sig
      pre = []
      params = sig.map do |p|
        kind, name = p[0]
        [kind == :scalar ? :sv : (kind == :array ? :av : :hv), name, l]
      end
      unless params.empty?
        pre << [:assign, "=", [:mylist, params, l], [:av, "_", l], l]
        sig.each_with_index do |p, idx|
          next unless p[1]
          cond = [:binop, "<", [:av, "_", l], [:num, idx + 1, l], l]
          pre << [:if, [[cond, [:block, [[:assign, "=", params[idx], p[1], l]], l]]], nil, l]
        end
      end
      [:block, pre + block[1], block[2]]
    end
  end
end

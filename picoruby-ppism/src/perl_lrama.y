/*
 * The Perl subset grammar for Lrama (the :lrama strategy).
 * Regenerate perl_lrama.c with `picorake generate:lrama`.
 *
 * It builds the same tree as DescentParser (lib/ppism/descent_parser.rb).
 * Where the hand-written parser decides by looking at the next token or at
 * where a word stands, yylex does the same and hands the grammar a different
 * terminal, the way Perl's own toke.c feeds perly.y. yylex sees the whole
 * token array and keeps a stack of the open brackets with what each one
 * opened (a block, an anonymous hash, a subscript, ...), so `{` and the words
 * reach the grammar already told apart. That keeps the grammar free of
 * conflicts without bending the tree.
 *
 * Line numbers come from locations: @n.first_line is the line of the first
 * token of the n-th symbol, which is what the descent parser records.
 */

%{
#include <stdarg.h>
#include <string.h>
#include <mruby.h>
#include <mruby/array.h>
#include <mruby/string.h>
#include "ppism_lrama.h"

/* Lrama has no api.prefix; rename by hand so the symbol cannot clash with
 * another yacc parser linked into the same PicoRuby image. */
#define yyparse ppism_lrama_yyparse
%}

%union {
  mrb_value node;
}

%code provides {
static int yylex(YYSTYPE *lval, YYLTYPE *lloc, ppism_lrama_state *p);
static void yyerror(YYLTYPE *lloc, ppism_lrama_state *p, const char *msg);

static mrb_value keep(ppism_lrama_state *p, mrb_value v);
static mrb_value sym(ppism_lrama_state *p, const char *name);
static mrb_value line_v(ppism_lrama_state *p, int line);
static mrb_value str(ppism_lrama_state *p, const char *s);
static mrb_value ary(ppism_lrama_state *p);
static mrb_value push(ppism_lrama_state *p, mrb_value a, mrb_value v);
static mrb_value nd(ppism_lrama_state *p, int line, const char *t, int n, ...);
static mrb_value pair(ppism_lrama_state *p, mrb_value a, mrb_value b);
static mrb_value one(ppism_lrama_state *p, mrb_value a);
static mrb_bool is(ppism_lrama_state *p, mrb_value node, const char *t);
static mrb_value list_items(ppism_lrama_state *p, mrb_value node);
static mrb_value as_list(ppism_lrama_state *p, mrb_value node, int line);
static mrb_value index_list(ppism_lrama_state *p, mrb_value node, int line);
static mrb_value qw_list(ppism_lrama_state *p, mrb_value words, int line);
static mrb_value paren(ppism_lrama_state *p, mrb_value inner, mrb_bool repeated, int line);
static mrb_value modifier(ppism_lrama_state *p, const char *kw, mrb_value stmt, mrb_value cond, int line);
static mrb_value binop(ppism_lrama_state *p, mrb_value op, mrb_value a, mrb_value b, int line);
static mrb_value deref(ppism_lrama_state *p, mrb_value sigil, mrb_value inner, int line);
static mrb_value fh_node(ppism_lrama_state *p, mrb_value fh, int line);
static mrb_value print_call(ppism_lrama_state *p, mrb_value name, mrb_value fh, mrb_value args, int line);
static mrb_value block_op(ppism_lrama_state *p, mrb_value name, mrb_value fn, mrb_value args, int line);
static mrb_value sub_body(ppism_lrama_state *p, mrb_value sig, mrb_value block, int line);
static mrb_value decl(ppism_lrama_state *p, const char *kind, mrb_value vars, int line);
static mrb_value var_node(ppism_lrama_state *p, mrb_value tok, int line);
static mrb_bool str_is(mrb_value v, const char *s);
static mrb_value attr_names(ppism_lrama_state *p, mrb_value attrs);
static mrb_value class_node(ppism_lrama_state *p, mrb_value name, mrb_value attrs, mrb_value stmts, int block_line, int line);
}

%define api.pure
%locations
%parse-param {ppism_lrama_state *p}
%lex-param {ppism_lrama_state *p}

/* Terms. TERMNODE arrives already turned into a node (strings, patterns,
 * <STDIN>; see ppism_lrama.c). */
%token <node> NUM STR TERMNODE SCALAR ARRAY HASH ARYLEN QW
/* Words, sorted by yylex from where they stand and what follows them:
 * FUNC is followed by '(', WORD0 by the end of a list (no arguments),
 * UNIOP is a named unary operator with its one argument, LISTOP takes a
 * list. The rest name what the descent parser makes of a word in one spot:
 * FATWORD before =>, CLASSWORD before ->, METHNAME after ->, AMPNAME after
 * &, BAREKEY in {word}, DEREF_NAME in ${word}, ISACLASS after isa, SORTNAME
 * in `sort NAME LIST`, FHWORD a print filehandle, LOOPLABEL after next/last,
 * LABEL before ':', NAME after sub, PKG_NAME after package. */
%token <node> FUNC WORD0 UNIOP LISTOP NAME FATWORD CLASSWORD PKGNAME METHNAME AMPNAME
%token <node> BAREKEY DEREF_NAME ISACLASS SORTNAME FHWORD FHSCALAR LOOPLABEL LABEL PKG_NAME
/* print/say/printf and map/grep/sort/first...: PRINT0 has no arguments,
 * the _P forms are followed by their own '('. */
%token <node> PRINT PRINT0 PRINT_P BLOCKOP BLOCKOP_P
%token <node> ASSIGN OROR ANDAND BITOR BITAND EQOP RELOP ISA SHIFTOP CONCAT MULOP POW INC DEC DOTDOT BIND
/* Statement words. IF..FOR also serve as modifiers: the grammar tells the
 * two apart by what came before. The others only open a statement. */
%token <node> IF UNLESS WHILE UNTIL FOR ELSIF ELSE SUBDEF ANONSUB RETURN LAST NEXT REDO
%token <node> DO DO_STMT DOWHILE DOUNTIL EVAL TRY CATCH FINALLY PACKAGE YADA USE_PARENT PRAGMA
%token <node> MY OUR STATE LOCAL OR XOR AND NOT
/* defer, class (block or statement form) with field / method / ADJUST.
 * CLASS_END and CLASS_END_KW are made up by yylex: a statement-form class
 * runs to the end of input or to the next class/package word. ATTR is one
 * whole `:name` or `:name(arg)` after a class name or a field variable. */
%token <node> DEFER CLASS CLASS_NAME CLASS_END CLASS_END_KW ATTR FIELD METHOD_KW ADJUST
/* Inside an expression: __SUB__, return (XRETURN0 with nothing after it),
 * last/next/redo, and `not` in term position (it takes an assignment). */
%token <node> SUBWORD XRETURN XRETURN0 XLAST XNEXT XREDO TNOT
/* Sigils in front of a reference ($$r, @{...}), & before a sub, \ and the
 * & after it, -> and ->@* */
%token <node> SIGIL_S SIGIL_A SIGIL_H SIGIL_N AMP REF REFAMP ARROW DEREF_STAR
/* The kinds of '{' and '(' that yylex tells apart. '{' itself opens a block. */
%token <node> ANON_LBRACE SUB_LBRACE SLICE_LBRACE DEREF_LBRACE FH_LBRACE DECL_LPAREN SIG_LPAREN
/* ')' of a parenthesized expression followed by x: (X) x N is a list. */
%token <node> RPAREN_X
/* A sub signature: a variable, and the = before its default. */
%token <node> SIGVAR SIGDEF
%token <node> '+' '-' '!' '~'
/* An operator the subset does not have (::, ...). No rule uses it, so it
 * is always a syntax error, as in the descent parser. */
%token BADTOK

%type <node> body stmts lsimple simple nomod base compound block cond elsifs else_opt
%type <node> foreach_list opt_expr lowexpr comma items expr term post subs primary hsub
%type <node> myvar myvars localvars deref_target fh bfn sig_opt sigparams class_attrs decl_kw

/* Loosest first, as in perlop. */
%nonassoc LOWEST
%left OR XOR
%left AND
%right NOT
%left ','
/* ':' shares the level of '=' so that `$a ? $b : $c = 1` gives the else
 * branch the assignment, as the descent parser does (it reads the branch
 * with parse_assign). Perl itself would assign to the whole ?: instead. */
%right ASSIGN ':'
%right '?'
%nonassoc DOTDOT
%left OROR
%left ANDAND
%left BITOR
%left BITAND
%left EQOP
%left RELOP ISA
/* A named unary operator takes its argument at the level of << >>. */
%nonassoc UNIOP
%left SHIFTOP
%left '+' '-' CONCAT
%left MULOP
%left BIND
%right '!' '~' REF UMINUS
%right POW
%nonassoc INC DEC
/* `local ($a $b)` needs no comma between its terms (parse_decl), so where a
 * term could end, a '[' or '(' could also start the next one. Like the
 * descent parser, the term takes it: $a [1] is $a[1]. The rules that end a
 * term before a possible '[' or '(' carry %prec NOSUFFIX. */
%nonassoc NOSUFFIX
%nonassoc '(' '['

%%

program
  : body { p->result = nd(p, 1, "block", 1, $1); }
  ;

/* A simple statement needs its ';' unless it is the last one in the block. */
body
  : stmts
  | stmts lsimple { $$ = push(p, $1, $2); }
  ;

stmts
  : %empty { $$ = ary(p); }
  | stmts ';'
  | stmts compound { $$ = mrb_nil_p($2) ? $1 : push(p, $1, $2); }
  | stmts lsimple ';' { $$ = push(p, $1, $2); }
  | stmts USE_PARENT { $$ = push(p, $1, $2); }
  | stmts PRAGMA { $$ = push(p, $1, $2); }
  ;

block
  : '{' body '}' { $$ = nd(p, @1.first_line, "block", 1, $2); }
  ;

/* A label wraps the whole statement after it, modifiers included. */
lsimple
  : simple
  | nomod
  | LABEL ':' lsimple { $$ = nd(p, @1.first_line, "label", 2, $1, $3); }
  ;

/* Statements that take no modifier. */
nomod
  : PACKAGE PKG_NAME { $$ = nd(p, @1.first_line, "package", 1, $2); }
  | YADA { $$ = nd(p, @1.first_line, "yada", 0); }
  | FIELD myvar class_attrs { $$ = nd(p, @1.first_line, "field", 3, $2, attr_names(p, $3), mrb_nil_value()); }
  | FIELD myvar class_attrs ASSIGN expr
      {
        $$ = nd(p, @1.first_line, "field", 3, $2, attr_names(p, $3), $5);
      }
  | DO_STMT block DOWHILE lowexpr { $$ = nd(p, @1.first_line, "do_while", 2, $2, $4); }
  | DO_STMT block DOUNTIL lowexpr
      {
        $$ = nd(p, @1.first_line, "do_while", 2, $2, nd(p, @1.first_line, "not", 1, $4));
      }
  ;

simple
  : base
  | simple IF lowexpr { $$ = modifier(p, "if", $1, $3, @2.first_line); }
  | simple UNLESS lowexpr { $$ = modifier(p, "unless", $1, $3, @2.first_line); }
  | simple WHILE lowexpr { $$ = modifier(p, "while", $1, $3, @2.first_line); }
  | simple UNTIL lowexpr { $$ = modifier(p, "until", $1, $3, @2.first_line); }
  | simple FOR lowexpr { $$ = modifier(p, "for", $1, $3, @2.first_line); }
  ;

base
  : lowexpr
  | RETURN { $$ = nd(p, @1.first_line, "return", 1, mrb_nil_value()); }
  | RETURN lowexpr { $$ = nd(p, @1.first_line, "return", 1, $2); }
  | LAST { $$ = nd(p, @1.first_line, "last", 0); }
  | LAST LOOPLABEL { $$ = nd(p, @1.first_line, "last", 1, $2); }
  | NEXT { $$ = nd(p, @1.first_line, "next", 0); }
  | NEXT LOOPLABEL { $$ = nd(p, @1.first_line, "next", 1, $2); }
  | REDO { $$ = nd(p, @1.first_line, "redo", 0); }
  | REDO LOOPLABEL { $$ = nd(p, @1.first_line, "redo", 1, $2); }
  /* do BLOCK opening a statement takes nothing but modifiers after it. */
  | DO_STMT block { $$ = nd(p, @1.first_line, "do_block", 1, $2); }
  ;

compound
  : IF cond block elsifs else_opt
      {
        mrb_value clauses = one(p, pair(p, $2, $3));
        mrb_ary_concat(p->mrb, clauses, $4);
        $$ = nd(p, @1.first_line, "if", 2, clauses, $5);
      }
  | UNLESS cond block elsifs else_opt
      {
        mrb_value c = nd(p, @1.first_line, "not", 1, $2);
        mrb_value clauses = one(p, pair(p, c, $3));
        mrb_ary_concat(p->mrb, clauses, $4);
        $$ = nd(p, @1.first_line, "if", 2, clauses, $5);
      }
  | WHILE cond block { $$ = nd(p, @1.first_line, "while", 2, $2, $3); }
  | WHILE '(' ')' block
      {
        $$ = nd(p, @1.first_line, "while", 2, nd(p, @1.first_line, "num", 1, mrb_int_value(p->mrb, 1)), $4);
      }
  | UNTIL cond block
      {
        $$ = nd(p, @1.first_line, "while", 2, nd(p, @1.first_line, "not", 1, $2), $3);
      }
  | UNTIL '(' ')' block
      {
        mrb_value one_v = nd(p, @1.first_line, "num", 1, mrb_int_value(p->mrb, 1));
        $$ = nd(p, @1.first_line, "while", 2, nd(p, @1.first_line, "not", 1, one_v), $4);
      }
  | FOR decl_kw myvar foreach_list block
      {
        mrb_value var = nd(p, @1.first_line, str_is($2, "our") ? "our" : "my", 1, one(p, $3));
        $$ = nd(p, @1.first_line, "foreach", 3, var, $4, $5);
      }
  | FOR decl_kw DECL_LPAREN myvars ')' foreach_list block
      {
        mrb_value var = nd(p, @3.first_line, "mylist", 1, $4);
        $$ = nd(p, @1.first_line, "foreach", 3, var, $6, $7);
      }
  | FOR SCALAR foreach_list block
      {
        $$ = nd(p, @1.first_line, "foreach", 3, nd(p, @2.first_line, "sv", 1, $2), $3, $4);
      }
  | FOR '(' lowexpr ')' block
      {
        mrb_value var = nd(p, @1.first_line, "sv", 1, str(p, "_"));
        $$ = nd(p, @1.first_line, "foreach", 3, var, as_list(p, $3, @1.first_line), $5);
      }
  | FOR '(' opt_expr ';' opt_expr ';' opt_expr ')' block
      {
        $$ = nd(p, @1.first_line, "cfor", 4, $3, $5, $7, $9);
      }
  | block { $$ = nd(p, @1.first_line, "bare_block", 1, $1); }
  /* `sub NAME;` declares only: the descent parser keeps no statement. */
  | SUBDEF NAME ';' { $$ = mrb_nil_value(); }
  | SUBDEF NAME sig_opt block
      {
        $$ = nd(p, @1.first_line, "sub", 2, $2, sub_body(p, $3, $4, @1.first_line));
      }
  | PACKAGE PKG_NAME block { $$ = nd(p, @1.first_line, "package_block", 2, $2, $3); }
  | DEFER block { $$ = nd(p, @1.first_line, "defer", 1, $2); }
  | ADJUST block { $$ = nd(p, @1.first_line, "adjust", 1, $2); }
  | METHOD_KW NAME sig_opt block
      {
        $$ = nd(p, @1.first_line, "method_def", 2, $2, sub_body(p, $3, $4, @1.first_line));
      }
  | CLASS CLASS_NAME class_attrs block
      {
        $$ = class_node(p, $2, $3, mrb_ary_ref(p->mrb, $4, 1), (int)mrb_integer(mrb_ary_ref(p->mrb, $4, 2)), @1.first_line);
      }
  /* class NAME; takes the statements up to the next class/package word
   * (CLASS_END_KW: the last one needs its ';') or to the end of input. */
  | CLASS CLASS_NAME class_attrs CLASS_END { $$ = class_node(p, $2, $3, ary(p), @1.first_line, @1.first_line); }
  | CLASS CLASS_NAME class_attrs ';' body CLASS_END { $$ = class_node(p, $2, $3, $5, @1.first_line, @1.first_line); }
  | CLASS CLASS_NAME class_attrs ';' stmts CLASS_END_KW { $$ = class_node(p, $2, $3, $5, @1.first_line, @1.first_line); }
  | TRY block CATCH '(' SCALAR ')' block
      {
        $$ = nd(p, @1.first_line, "try", 3, $2, nd(p, @5.first_line, "sv", 1, $5), $7);
      }
  | TRY block CATCH '(' SCALAR ')' block FINALLY block
      {
        $$ = nd(p, @1.first_line, "try", 4, $2, nd(p, @5.first_line, "sv", 1, $5), $7, $9);
      }
  | LABEL ':' compound { $$ = nd(p, @1.first_line, "label", 2, $1, $3); }
  ;

/* foreach our $x makes [:our, ...]; my and state make [:my, ...], as parse_for does. */
class_attrs
  : %empty { $$ = ary(p); }
  | class_attrs ATTR { $$ = push(p, $1, $2); }
  ;

decl_kw
  : MY
  | OUR
  | STATE
  ;

cond
  : '(' lowexpr ')' { $$ = $2; }
  ;

elsifs
  : %empty { $$ = ary(p); }
  | elsifs ELSIF cond block { $$ = push(p, $1, pair(p, $3, $4)); }
  ;

else_opt
  : %empty { $$ = mrb_nil_value(); }
  | ELSE block { $$ = $2; }
  ;

foreach_list
  : '(' ')' { $$ = nd(p, @1.first_line, "list", 1, ary(p)); }
  | '(' lowexpr ')' { $$ = as_list(p, $2, @1.first_line); }
  ;

opt_expr
  : %empty { $$ = mrb_nil_value(); }
  | lowexpr
  ;

/* A signature is a list of [variable token, default or nil]; sub_body turns
 * it into statements. */
sig_opt
  : %empty { $$ = mrb_nil_value(); }
  | SIG_LPAREN sigparams ')' { $$ = $2; }
  ;

sigparams
  : %empty { $$ = ary(p); }
  | sigparams SIGVAR { $$ = push(p, $1, pair(p, $2, mrb_nil_value())); }
  | sigparams SIGVAR SIGDEF expr { $$ = push(p, $1, pair(p, $2, $4)); }
  ;

/* or / xor / and record the line of their right operand: the descent parser
 * reads the line after it has stepped over the word. */
lowexpr
  : lowexpr OR lowexpr { $$ = nd(p, @3.first_line, "or", 2, $1, $3); }
  | lowexpr XOR lowexpr { $$ = nd(p, @3.first_line, "binop", 3, str(p, "xor"), $1, $3); }
  | lowexpr AND lowexpr { $$ = nd(p, @3.first_line, "and", 2, $1, $3); }
  | NOT lowexpr { $$ = nd(p, @1.first_line, "not", 1, $2); }
  | comma
  ;

/* A trailing comma is allowed; what may follow it is exactly what may
 * follow the list, the descent parser's list_end?. */
comma
  : expr %prec LOWEST
  | expr ',' { $$ = nd(p, @1.first_line, "list", 1, one(p, $1)); }
  | items %prec LOWEST { $$ = nd(p, @1.first_line, "list", 1, $1); }
  | items ',' { $$ = nd(p, @1.first_line, "list", 1, $1); }
  ;

items
  : expr ',' expr { $$ = push(p, one(p, $1), $3); }
  | items ',' expr { $$ = push(p, $1, $3); }
  ;

expr
  : term
  | term POW expr { $$ = nd(p, @1.first_line, "binop", 3, $2, $1, $3); }
  | '!' expr %prec UMINUS { $$ = nd(p, @1.first_line, "not", 1, $2); }
  | '~' expr %prec UMINUS { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  | '-' expr %prec UMINUS { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  | '+' expr %prec UMINUS { $$ = $2; }
  | REF expr %prec UMINUS { $$ = nd(p, @1.first_line, "ref", 1, $2); }
  | REF REFAMP AMPNAME
      {
        $$ = nd(p, @1.first_line, "ref", 1, nd(p, @1.first_line, "funcref", 1, $3));
      }
  | expr BIND expr { $$ = nd(p, @2.first_line, "bind", 3, $2, $1, $3); }
  | expr MULOP expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr '+' expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr '-' expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr CONCAT expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr SHIFTOP expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr RELOP expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr ISA expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr ISA ISACLASS { $$ = binop(p, $2, $1, nd(p, @2.first_line, "str", 1, $3), @2.first_line); }
  | expr EQOP expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr BITAND expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr BITOR expr { $$ = binop(p, $2, $1, $3, @2.first_line); }
  | expr ANDAND expr { $$ = nd(p, @2.first_line, "and", 2, $1, $3); }
  | expr OROR expr
      {
        if (RSTRING_PTR($2)[0] == '^') $$ = binop(p, $2, $1, $3, @2.first_line);
        else $$ = nd(p, @2.first_line, RSTRING_PTR($2)[0] == '/' ? "or_d" : "or", 2, $1, $3);
      }
  | expr DOTDOT expr { $$ = nd(p, @1.first_line, "range", 2, $1, $3); }
  | expr '?' expr ':' expr { $$ = nd(p, @1.first_line, "cond", 3, $1, $3, $5); }
  | expr ASSIGN expr { $$ = nd(p, @1.first_line, "assign", 3, $2, $1, $3); }
  /* Calls whose arguments run to the right end like an operand. They stand
   * here, not in primary, so that no ** or ++ can attach to the call itself:
   * the arguments take those, as in the descent parser. When nothing may
   * follow (%prec LOWEST), a '+' or '-' after them starts an argument. */
  | TNOT expr %prec ASSIGN { $$ = nd(p, @1.first_line, "not", 1, $2); }
  | XRETURN comma { $$ = nd(p, @1.first_line, "return", 1, $2); }
  | LISTOP comma { $$ = nd(p, @1.first_line, "call", 2, $1, list_items(p, $2)); }
  | UNIOP expr %prec UNIOP { $$ = nd(p, @1.first_line, "call", 2, $1, one(p, $2)); }
  | PRINT comma { $$ = print_call(p, $1, mrb_nil_value(), list_items(p, $2), @1.first_line); }
  | PRINT fh %prec LOWEST { $$ = print_call(p, $1, $2, ary(p), @1.first_line); }
  | PRINT fh comma { $$ = print_call(p, $1, $2, list_items(p, $3), @1.first_line); }
  | BLOCKOP %prec LOWEST { $$ = block_op(p, $1, mrb_nil_value(), ary(p), @1.first_line); }
  | BLOCKOP comma { $$ = block_op(p, $1, mrb_nil_value(), list_items(p, $2), @1.first_line); }
  | BLOCKOP bfn %prec LOWEST { $$ = block_op(p, $1, $2, ary(p), @1.first_line); }
  | BLOCKOP bfn comma { $$ = block_op(p, $1, $2, list_items(p, $3), @1.first_line); }
  | BLOCKOP bfn ',' %prec LOWEST { $$ = block_op(p, $1, $2, ary(p), @1.first_line); }
  | BLOCKOP bfn ',' comma { $$ = block_op(p, $1, $2, list_items(p, $4), @1.first_line); }
  | BLOCKOP SORTNAME %prec LOWEST
      {
        $$ = block_op(p, $1, nd(p, @1.first_line, "funcref", 1, $2), ary(p), @1.first_line);
      }
  | BLOCKOP SORTNAME comma
      {
        $$ = block_op(p, $1, nd(p, @1.first_line, "funcref", 1, $2), list_items(p, $3), @1.first_line);
      }
  ;

/* Only one postfix ++/-- and only on a subscripted term, as in parse_incdec.
 * local takes one such term, or a list of them. */
term
  : post
  | post INC { $$ = nd(p, @1.first_line, "postfix", 2, $2, $1); }
  | post DEC { $$ = nd(p, @1.first_line, "postfix", 2, $2, $1); }
  | INC term { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  | DEC term { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  | LOCAL post { $$ = nd(p, @2.first_line, "local", 1, one(p, $2)); }
  | LOCAL DECL_LPAREN localvars ')' { $$ = nd(p, @2.first_line, "local", 1, $3); }
  ;

/* A term with its arrows: ->(...), ->@*, ->method. */
post
  : primary
  | subs %prec NOSUFFIX
  | post ARROW '(' ')' { $$ = nd(p, @2.first_line, "call_ref", 2, $1, ary(p)); }
  | post ARROW '(' lowexpr ')' { $$ = nd(p, @2.first_line, "call_ref", 2, $1, list_items(p, $4)); }
  | post ARROW SIGIL_A '[' lowexpr ']'
      {
        $$ = nd(p, @2.first_line, "aslice_ref", 2, $1, index_list(p, $5, @2.first_line));
      }
  | post ARROW SIGIL_A SLICE_LBRACE lowexpr '}'
      {
        $$ = nd(p, @2.first_line, "hslice_ref", 2, $1, index_list(p, $5, @2.first_line));
      }
  | post ARROW DEREF_STAR
      {
        $$ = nd(p, @2.first_line, "deref", 2, keep(p, mrb_str_substr(p->mrb, $3, 0, 1)), $1);
      }
  | post ARROW METHNAME %prec NOSUFFIX { $$ = nd(p, @2.first_line, "method", 3, $1, $3, ary(p)); }
  | post ARROW METHNAME '(' ')' { $$ = nd(p, @2.first_line, "method", 3, $1, $3, ary(p)); }
  | post ARROW METHNAME '(' lowexpr ')'
      {
        $$ = nd(p, @2.first_line, "method", 3, $1, $3, list_items(p, $5));
      }
  ;

/* The subscripts (:elem :helem :index :hindex). Only after one of these
 * may the arrow be left out: $r->[0][1], $m[1][0]. */
subs
  : SCALAR '[' lowexpr ']' { $$ = nd(p, @1.first_line, "elem", 2, $1, $3); }
  | SCALAR hsub { $$ = nd(p, @1.first_line, "helem", 2, $1, $2); }
  | SIGIL_S deref_target '[' lowexpr ']' { $$ = nd(p, @1.first_line, "index", 2, $2, $4); }
  | SIGIL_S deref_target hsub { $$ = nd(p, @1.first_line, "hindex", 2, $2, $3); }
  | post ARROW '[' lowexpr ']' { $$ = nd(p, @2.first_line, "index", 2, $1, $4); }
  | post ARROW hsub { $$ = nd(p, @2.first_line, "hindex", 2, $1, $3); }
  | subs '[' lowexpr ']' { $$ = nd(p, @2.first_line, "index", 2, $1, $3); }
  | subs hsub { $$ = nd(p, @2.first_line, "hindex", 2, $1, $2); }
  ;

/* {word} and {-word} are strings; anything else is an expression. */
hsub
  : SUB_LBRACE BAREKEY '}' { $$ = nd(p, @1.first_line, "str", 1, $2); }
  | SUB_LBRACE '-' BAREKEY '}'
      {
        mrb_value s = keep(p, mrb_str_new_lit(p->mrb, "-"));
        mrb_str_concat(p->mrb, s, $3);
        $$ = nd(p, @1.first_line, "str", 1, s);
      }
  | SUB_LBRACE lowexpr '}' { $$ = $2; }
  ;

primary
  : NUM { $$ = nd(p, @1.first_line, "num", 1, $1); }
  | STR { $$ = nd(p, @1.first_line, "str", 1, $1); }
  | TERMNODE
  | SCALAR %prec NOSUFFIX { $$ = nd(p, @1.first_line, "sv", 1, $1); }
  | ARRAY %prec NOSUFFIX { $$ = nd(p, @1.first_line, "av", 1, $1); }
  | HASH %prec NOSUFFIX { $$ = nd(p, @1.first_line, "hv", 1, $1); }
  | ARYLEN { $$ = nd(p, @1.first_line, "arylen", 1, $1); }
  | QW { $$ = qw_list(p, $1, @1.first_line); }
  | ARRAY '[' lowexpr ']'
      {
        $$ = nd(p, @1.first_line, "slice", 2, $1, index_list(p, $3, @1.first_line));
      }
  | ARRAY hsub
      {
        $$ = nd(p, @1.first_line, "hslice", 2, $1, index_list(p, $2, @1.first_line));
      }
  | HASH SLICE_LBRACE lowexpr '}'
      {
        $$ = nd(p, @1.first_line, "kvslice", 2, $1, index_list(p, $3, @1.first_line));
      }
  | HASH '[' lowexpr ']'
      {
        $$ = nd(p, @1.first_line, "kvslice_index", 2, $1, index_list(p, $3, @1.first_line));
      }
  | '(' ')' %prec NOSUFFIX { $$ = nd(p, @1.first_line, "list", 1, ary(p)); }
  | '(' RPAREN_X { $$ = nd(p, @1.first_line, "list", 1, ary(p)); }
  | '(' lowexpr ')' %prec NOSUFFIX { $$ = paren(p, $2, FALSE, @1.first_line); }
  | '(' lowexpr RPAREN_X { $$ = paren(p, $2, TRUE, @1.first_line); }
  | '(' ')' '[' lowexpr ']'
      {
        mrb_value l = nd(p, @1.first_line, "list", 1, ary(p));
        $$ = nd(p, @1.first_line, "lslice", 2, l, index_list(p, $4, @1.first_line));
      }
  | '(' lowexpr ')' '[' lowexpr ']'
      {
        $$ = nd(p, @1.first_line, "lslice", 2, index_list(p, $2, @1.first_line),
                index_list(p, $5, @1.first_line));
      }
  | '[' ']' { $$ = nd(p, @1.first_line, "anon_array", 1, ary(p)); }
  | '[' lowexpr ']' { $$ = nd(p, @1.first_line, "anon_array", 1, list_items(p, $2)); }
  | ANON_LBRACE '}' { $$ = nd(p, @1.first_line, "anon_hash", 1, ary(p)); }
  | ANON_LBRACE lowexpr '}' { $$ = nd(p, @1.first_line, "anon_hash", 1, list_items(p, $2)); }
  | FUNC '(' ')' { $$ = nd(p, @1.first_line, "call", 2, $1, ary(p)); }
  | FUNC '(' lowexpr ')' { $$ = nd(p, @1.first_line, "call", 2, $1, list_items(p, $3)); }
  | WORD0 { $$ = nd(p, @1.first_line, "call", 2, $1, ary(p)); }
  | PRINT0 { $$ = print_call(p, $1, mrb_nil_value(), ary(p), @1.first_line); }
  | FATWORD { $$ = nd(p, @1.first_line, "str", 1, $1); }
  | CLASSWORD { $$ = nd(p, @1.first_line, "str", 1, $1); }
  | PKGNAME { $$ = nd(p, @1.first_line, "package_name", 0); }
  | SUBWORD { $$ = nd(p, @1.first_line, "call", 2, $1, ary(p)); }
  | XRETURN0 { $$ = nd(p, @1.first_line, "return", 1, mrb_nil_value()); }
  | XLAST { $$ = nd(p, @1.first_line, "last", 0); }
  | XLAST LOOPLABEL { $$ = nd(p, @1.first_line, "last", 1, $2); }
  | XNEXT { $$ = nd(p, @1.first_line, "next", 0); }
  | XNEXT LOOPLABEL { $$ = nd(p, @1.first_line, "next", 1, $2); }
  | XREDO { $$ = nd(p, @1.first_line, "redo", 0); }
  | XREDO LOOPLABEL { $$ = nd(p, @1.first_line, "redo", 1, $2); }
  /* parse_decl records the line of what follows the keyword. */
  | MY myvar { $$ = decl(p, "my", one(p, $2), @2.first_line); }
  | MY DECL_LPAREN myvars ')' { $$ = decl(p, "mylist", $3, @2.first_line); }
  | OUR myvar { $$ = decl(p, "our", one(p, $2), @2.first_line); }
  | OUR DECL_LPAREN myvars ')' { $$ = decl(p, "our", $3, @2.first_line); }
  | STATE myvar { $$ = decl(p, "state", one(p, $2), @2.first_line); }
  | STATE DECL_LPAREN myvars ')' { $$ = decl(p, "state", $3, @2.first_line); }
  | SIGIL_S deref_target %prec NOSUFFIX { $$ = deref(p, $1, $2, @1.first_line); }
  | SIGIL_A deref_target { $$ = deref(p, $1, $2, @1.first_line); }
  | SIGIL_H deref_target { $$ = deref(p, $1, $2, @1.first_line); }
  | SIGIL_N deref_target { $$ = deref(p, $1, $2, @1.first_line); }
  | AMP AMPNAME %prec NOSUFFIX { $$ = nd(p, @1.first_line, "call", 2, $2, ary(p)); }
  | AMP AMPNAME '(' ')' { $$ = nd(p, @1.first_line, "call", 2, $2, ary(p)); }
  | AMP AMPNAME '(' lowexpr ')' { $$ = nd(p, @1.first_line, "call", 2, $2, list_items(p, $4)); }
  | AMP deref_target %prec NOSUFFIX { $$ = nd(p, @1.first_line, "call_ref", 2, $2, ary(p)); }
  | AMP deref_target '(' ')' { $$ = nd(p, @1.first_line, "call_ref", 2, $2, ary(p)); }
  | AMP deref_target '(' lowexpr ')'
      {
        $$ = nd(p, @1.first_line, "call_ref", 2, $2, list_items(p, $4));
      }
  | ANONSUB sig_opt block
      {
        $$ = nd(p, @1.first_line, "anon_sub", 1, sub_body(p, $2, $3, @1.first_line));
      }
  | DO block { $$ = nd(p, @1.first_line, "do_block", 1, $2); }
  | EVAL block { $$ = nd(p, @1.first_line, "eval_block", 1, $2); }
  | PRINT_P '(' ')' { $$ = print_call(p, $1, mrb_nil_value(), ary(p), @1.first_line); }
  | PRINT_P '(' lowexpr ')'
      {
        $$ = print_call(p, $1, mrb_nil_value(), list_items(p, $3), @1.first_line);
      }
  | PRINT_P '(' fh ')' { $$ = print_call(p, $1, $3, ary(p), @1.first_line); }
  | PRINT_P '(' fh lowexpr ')' { $$ = print_call(p, $1, $3, list_items(p, $4), @1.first_line); }
  | BLOCKOP_P '(' ')' { $$ = block_op(p, $1, mrb_nil_value(), ary(p), @1.first_line); }
  | BLOCKOP_P '(' lowexpr ')'
      {
        $$ = block_op(p, $1, mrb_nil_value(), list_items(p, $3), @1.first_line);
      }
  | BLOCKOP_P '(' bfn ')' { $$ = block_op(p, $1, $3, ary(p), @1.first_line); }
  | BLOCKOP_P '(' bfn lowexpr ')' { $$ = block_op(p, $1, $3, list_items(p, $4), @1.first_line); }
  | BLOCKOP_P '(' bfn ',' ')' { $$ = block_op(p, $1, $3, ary(p), @1.first_line); }
  | BLOCKOP_P '(' bfn ',' lowexpr ')'
      {
        $$ = block_op(p, $1, $3, list_items(p, $5), @1.first_line);
      }
  | BLOCKOP_P '(' SORTNAME ')'
      {
        $$ = block_op(p, $1, nd(p, @1.first_line, "funcref", 1, $3), ary(p), @1.first_line);
      }
  | BLOCKOP_P '(' SORTNAME lowexpr ')'
      {
        $$ = block_op(p, $1, nd(p, @1.first_line, "funcref", 1, $3), list_items(p, $4), @1.first_line);
      }
  ;

/* After a sigil or &: $name, ${ expr } or ${name} (kept as [:ident_name]). */
deref_target
  : SCALAR { $$ = nd(p, @1.first_line, "sv", 1, $1); }
  | DEREF_LBRACE DEREF_NAME '}'
      {
        mrb_value v[2];
        v[0] = sym(p, "ident_name");
        v[1] = $2;
        $$ = keep(p, mrb_ary_new_from_values(p->mrb, 2, v));
      }
  | DEREF_LBRACE lowexpr '}' { $$ = $2; }
  ;

/* print's filehandle: the name, the scalar, or the expression in braces.
 * print_call wraps it in [:fh, ..., line]. */
fh
  : FHWORD
  | FHSCALAR { $$ = nd(p, @1.first_line, "sv", 1, $1); }
  | FH_LBRACE lowexpr '}' { $$ = $2; }
  ;

bfn
  : block { $$ = nd(p, @1.first_line, "block_fn", 1, $1); }
  ;

myvar
  : SCALAR { $$ = nd(p, @1.first_line, "sv", 1, $1); }
  | ARRAY { $$ = nd(p, @1.first_line, "av", 1, $1); }
  | HASH { $$ = nd(p, @1.first_line, "hv", 1, $1); }
  ;

/* The commas between the variables are optional, as in parse_decl. */
myvars
  : %empty { $$ = ary(p); }
  | myvars myvar { $$ = push(p, $1, $2); }
  | myvars myvar ',' { $$ = push(p, $1, $2); }
  ;

localvars
  : %empty { $$ = ary(p); }
  | localvars post { $$ = push(p, $1, $2); }
  | localvars post ',' { $$ = push(p, $1, $2); }
  ;

%%

/* ---- tree building ------------------------------------------------------
 * The parser's value stack is plain C memory the GC cannot see, so every
 * value is pushed onto p->keep (reachable from the parser object) as soon as
 * it is made. Then the arena can go back to where the parse started: without
 * that, a long program would overflow a fixed-size arena (MRB_GC_FIXED_ARENA),
 * and that raises from inside yyparse. */

static mrb_value
keep(ppism_lrama_state *p, mrb_value v)
{
  mrb_ary_push(p->mrb, p->keep, v);
  mrb_gc_arena_restore(p->mrb, p->ai);
  return v;
}

static mrb_value
sym(ppism_lrama_state *p, const char *name)
{
  return mrb_symbol_value(mrb_intern_cstr(p->mrb, name));
}

static mrb_value
line_v(ppism_lrama_state *p, int line)
{
  return mrb_int_value(p->mrb, (mrb_int)line);
}

static mrb_value
str(ppism_lrama_state *p, const char *s)
{
  return keep(p, mrb_str_new_cstr(p->mrb, s));
}

static mrb_value
ary(ppism_lrama_state *p)
{
  return keep(p, mrb_ary_new(p->mrb));
}

static mrb_value
push(ppism_lrama_state *p, mrb_value a, mrb_value v)
{
  mrb_ary_push(p->mrb, a, v);
  return a;
}

/* [:t, child..., line]: the descent parser's node shape. */
static mrb_value
nd(ppism_lrama_state *p, int line, const char *t, int n, ...)
{
  mrb_value a = mrb_ary_new_capa(p->mrb, n + 2);
  va_list ap;
  int i;
  mrb_ary_push(p->mrb, a, sym(p, t));
  va_start(ap, n);
  for (i = 0; i < n; i++) mrb_ary_push(p->mrb, a, va_arg(ap, mrb_value));
  va_end(ap);
  mrb_ary_push(p->mrb, a, line_v(p, line));
  return keep(p, a);
}

static mrb_value
pair(ppism_lrama_state *p, mrb_value a, mrb_value b)
{
  mrb_value v[2];
  v[0] = a; v[1] = b;
  return keep(p, mrb_ary_new_from_values(p->mrb, 2, v));
}

static mrb_value
one(ppism_lrama_state *p, mrb_value a)
{
  return keep(p, mrb_ary_new_from_values(p->mrb, 1, &a));
}

static mrb_bool
is(ppism_lrama_state *p, mrb_value n, const char *t)
{
  mrb_value head;
  if (!mrb_array_p(n) || RARRAY_LEN(n) == 0) return FALSE;
  head = mrb_ary_ref(p->mrb, n, 0);
  return mrb_symbol_p(head) && mrb_symbol(head) == mrb_intern_cstr(p->mrb, t);
}

static mrb_value
list_items(ppism_lrama_state *p, mrb_value n)
{
  return is(p, n, "list") ? mrb_ary_ref(p->mrb, n, 1) : one(p, n);
}

static mrb_value
as_list(ppism_lrama_state *p, mrb_value n, int line)
{
  return is(p, n, "range") ? nd(p, line, "list", 1, one(p, n)) : n;
}

/* A slice's subscript is always a list. */
static mrb_value
index_list(ppism_lrama_state *p, mrb_value n, int line)
{
  return is(p, n, "list") ? n : nd(p, line, "list", 1, one(p, n));
}

static mrb_value
qw_list(ppism_lrama_state *p, mrb_value words, int line)
{
  mrb_value items = ary(p);
  mrb_int i;
  for (i = 0; i < RARRAY_LEN(words); i++) {
    push(p, items, nd(p, line, "str", 1, mrb_ary_ref(p->mrb, words, i)));
  }
  return nd(p, line, "list", 1, items);
}

/* Parens make a list only when Perl would see one (see parse_paren): they
 * hold a comma, a range, or are repeated with x. Otherwise they group. */
static mrb_value
paren(ppism_lrama_state *p, mrb_value inner, mrb_bool repeated, int line)
{
  if (is(p, inner, "list")) return inner;
  if (repeated || is(p, inner, "range")) return nd(p, line, "list", 1, one(p, inner));
  return inner;
}

/* `STMT if COND` and friends: the statement becomes a one-statement block. */
static mrb_value
modifier(ppism_lrama_state *p, const char *kw, mrb_value stmt, mrb_value cond, int line)
{
  mrb_value body = nd(p, line, "block", 1, one(p, stmt));
  if (strcmp(kw, "if") == 0) {
    return nd(p, line, "if", 2, one(p, pair(p, cond, body)), mrb_nil_value());
  }
  if (strcmp(kw, "unless") == 0) {
    mrb_value c = nd(p, line, "not", 1, cond);
    return nd(p, line, "if", 2, one(p, pair(p, c, body)), mrb_nil_value());
  }
  if (strcmp(kw, "while") == 0) {
    return nd(p, line, "while", 2, cond, body);
  }
  if (strcmp(kw, "until") == 0) {
    return nd(p, line, "while", 2, nd(p, line, "not", 1, cond), body);
  }
  return nd(p, line, "foreach", 3, nd(p, line, "sv", 1, str(p, "_")), as_list(p, cond, line), body);
}

static mrb_value
binop(ppism_lrama_state *p, mrb_value op, mrb_value a, mrb_value b, int line)
{
  return nd(p, line, "binop", 3, op, a, b);
}

/* $ @ % $# before a target. ${name} is just $name, @{name} just @name. */
static mrb_value
deref(ppism_lrama_state *p, mrb_value sigil, mrb_value inner, int line)
{
  if (is(p, inner, "ident_name")) {
    const char *t = RSTRING_LEN(sigil) == 2 ? "arylen" : RSTRING_PTR(sigil)[0] == '@' ? "av" :
                    RSTRING_PTR(sigil)[0] == '%' ? "hv" : "sv";
    return nd(p, line, t, 1, mrb_ary_ref(p->mrb, inner, 1));
  }
  return nd(p, line, "deref", 2, sigil, inner);
}

static mrb_value
fh_node(ppism_lrama_state *p, mrb_value fh, int line)
{
  return nd(p, line, "fh", 1, fh);
}

/* print/say/printf: the filehandle, if any, is the first argument. */
static mrb_value
print_call(ppism_lrama_state *p, mrb_value name, mrb_value fh, mrb_value args, int line)
{
  mrb_value all = args;
  if (!mrb_nil_p(fh)) {
    all = one(p, fh_node(p, fh, line));
    mrb_ary_concat(p->mrb, all, args);
  }
  return nd(p, line, "call", 2, name, all);
}

/* map/grep/sort/first...: the function is always the first argument. With
 * no block, map/grep turn their first argument into one (parse_block_list_op). */
static mrb_value
block_op(ppism_lrama_state *p, mrb_value name, mrb_value fn, mrb_value args, int line)
{
  mrb_value all;
  if (mrb_nil_p(fn) && !(RSTRING_LEN(name) == 4 && memcmp(RSTRING_PTR(name), "sort", 4) == 0)) {
    mrb_value first, first_line, blk;
    if (RARRAY_LEN(args) == 0) {
      /* The descent parser cannot go on here either. */
      p->error = TRUE;
      p->error_tok = p->last_tok;
      return nd(p, line, "call", 2, name, args);
    }
    first = mrb_ary_ref(p->mrb, args, 0);
    first_line = mrb_ary_ref(p->mrb, first, RARRAY_LEN(first) - 1);
    blk = nd(p, (int)mrb_integer(first_line), "block", 1, one(p, first));
    fn = nd(p, (int)mrb_integer(first_line), "block_fn", 1, blk);
    {
      mrb_value rest = ary(p);
      mrb_int i;
      for (i = 1; i < RARRAY_LEN(args); i++) push(p, rest, mrb_ary_ref(p->mrb, args, i));
      args = rest;
    }
  }
  if (mrb_nil_p(fn)) return nd(p, line, "call", 2, name, args);
  all = one(p, fn);
  mrb_ary_concat(p->mrb, all, args);
  return nd(p, line, "call", 2, name, all);
}

static mrb_value
var_node(ppism_lrama_state *p, mrb_value tok, int line)
{
  mrb_value type = mrb_ary_ref(p->mrb, tok, 0);
  mrb_value name = mrb_ary_ref(p->mrb, tok, 1);
  if (mrb_symbol(type) == p->s_array) return nd(p, line, "av", 1, name);
  if (mrb_symbol(type) == p->s_hash) return nd(p, line, "hv", 1, name);
  return nd(p, line, "sv", 1, name);
}

/* sub (...) { }: a signature becomes the statements that unpack @_, so the
 * tree needs no node of its own (parse_sub_body). */
static mrb_value
sub_body(ppism_lrama_state *p, mrb_value sig, mrb_value block, int line)
{
  mrb_value params, pre, stmts;
  mrb_int i;
  if (mrb_nil_p(sig) || RARRAY_LEN(sig) == 0) return block;
  params = ary(p);
  pre = ary(p);
  push(p, pre, mrb_nil_value());
  for (i = 0; i < RARRAY_LEN(sig); i++) {
    mrb_value entry = mrb_ary_ref(p->mrb, sig, i);
    mrb_value v = var_node(p, mrb_ary_ref(p->mrb, entry, 0), line);
    mrb_value dflt = mrb_ary_ref(p->mrb, entry, 1);
    push(p, params, v);
    if (!mrb_nil_p(dflt)) {
      mrb_value cond = nd(p, line, "binop", 3, str(p, "<"), nd(p, line, "av", 1, str(p, "_")),
                          nd(p, line, "num", 1, mrb_int_value(p->mrb, i + 1)));
      mrb_value set = nd(p, line, "assign", 3, str(p, "="), v, dflt);
      mrb_value body = nd(p, line, "block", 1, one(p, set));
      push(p, pre, nd(p, line, "if", 2, one(p, pair(p, cond, body)), mrb_nil_value()));
    }
  }
  mrb_ary_set(p->mrb, pre, 0,
              nd(p, line, "assign", 3, str(p, "="), nd(p, line, "mylist", 1, params),
                 nd(p, line, "av", 1, str(p, "_"))));
  stmts = mrb_ary_ref(p->mrb, block, 1);
  mrb_ary_concat(p->mrb, pre, stmts);
  return nd(p, (int)mrb_integer(mrb_ary_ref(p->mrb, block, 2)), "block", 1, pre);
}

/* ATTR values are [name, arg or nil]; a field keeps the names. */
static mrb_value
attr_names(ppism_lrama_state *p, mrb_value attrs)
{
  mrb_value names = ary(p);
  mrb_int i;
  for (i = 0; i < RARRAY_LEN(attrs); i++) {
    push(p, names, mrb_ary_ref(p->mrb, mrb_ary_ref(p->mrb, attrs, i), 0));
  }
  return names;
}

/* [:class, name, block, line]; :isa(P) opens the block with use_parent. */
static mrb_value
class_node(ppism_lrama_state *p, mrb_value name, mrb_value attrs, mrb_value stmts, int block_line, int line)
{
  mrb_value body = ary(p);
  mrb_int i;
  for (i = 0; i < RARRAY_LEN(attrs); i++) {
    mrb_value a = mrb_ary_ref(p->mrb, attrs, i);
    mrb_value arg = mrb_ary_ref(p->mrb, a, 1);
    if (str_is(mrb_ary_ref(p->mrb, a, 0), "isa") && !mrb_nil_p(arg)) {
      push(p, body, nd(p, line, "use_parent", 1, one(p, arg)));
    }
  }
  mrb_ary_concat(p->mrb, body, stmts);
  return nd(p, line, "class", 2, name, nd(p, block_line, "block", 1, body));
}

static mrb_value
decl(ppism_lrama_state *p, const char *kind, mrb_value vars, int line)
{
  return nd(p, line, kind, 1, vars);
}

/* ---- tokens ---------------------------------------------------------- */

/* What each open bracket opened, decided when yylex reads it. */
enum {
  BK_NONE,
  /* ( */
  BK_GROUP,    /* a parenthesized expression */
  BK_PAREN,    /* any other ( : call, condition, foreach list */
  BK_DECL,     /* my ( ... ), local ( ... ) */
  BK_SIGANON,  /* signature of sub (...) { } */
  BK_SIGNAMED, /* signature of sub NAME (...) { } */
  BK_BOPP,     /* map( ... ), sort( ... ) */
  BK_PRINTP,   /* print( ... ) */
  /* [ */
  BK_SUBSCR,   /* $a[ ], ->[ ], [ after a subscript */
  BK_SQ,       /* anonymous array, slice */
  /* { */
  BK_STMT,     /* a block that ends its statement: if, sub NAME, bare { } */
  BK_DOSTMT,   /* do { } opening a statement */
  BK_EXPR,     /* do { }, eval { }, sub { } inside an expression */
  BK_BFN,      /* map { } LIST */
  BK_ANON,     /* anonymous hash */
  BK_SUB,      /* hash subscript */
  BK_SLICE,    /* %h{ }, ->@{ } */
  BK_HSLICE,   /* @h{ } (its key reads like a subscript's) */
  BK_DEREF,    /* ${ }, @{ }, &{ } */
  BK_FH        /* print { } */
};

enum { SIG_NONE, SIG_PARAMS, SIG_DEFAULT, SIG_LISTOP };

static mrb_bool
str_is(mrb_value v, const char *s)
{
  size_t n = strlen(s);
  return mrb_string_p(v) && (size_t)RSTRING_LEN(v) == n && memcmp(RSTRING_PTR(v), s, n) == 0;
}

static mrb_bool
str_in(mrb_value v, const char *const *list)
{
  for (; *list; list++) {
    if (str_is(v, *list)) return TRUE;
  }
  return FALSE;
}

/* The word lists of DescentParser. */
static const char *const MODIFIERS[] = { "if", "unless", "while", "until", "for", "foreach", NULL };
static const char *const LOW_OPS[] = { "or", "and", "not", "xor", NULL };
static const char *const LIST_OPS[] = {
  "print", "say", "push", "unshift", "join", "printf", "die", "warn", "sprintf",
  "reverse", "sort", "map", "grep", "splice", "split", "return", "bless", "open",
  "unlink", "wantarray", "pack", "unpack", NULL
};
static const char *const NAMED_UNARY[] = {
  "shift", "pop", "scalar", "defined", "length", "lc", "uc", "lcfirst", "ucfirst",
  "int", "abs", "sqrt", "chr", "ord", "keys", "values", "each", "exists", "delete",
  "undef", "hex", "oct", "exp", "log", "sin", "cos", "rand", "srand", "chomp", "chop",
  "ref", "close", "exit", "chdir", "rmdir", "readline", "quotemeta", "fc", "lock",
  "-e", "-f", "-d", "-s", "-z", "-r", "-w", "-x", "-l", NULL
};
static const char *const OTHER_BUILTINS[] = {
  "my", "our", "local", "state", "sub", "do", "eval", "__PACKAGE__", "__SUB__", NULL
};
static const char *const DECLARATORS[] = { "my", "our", "local", "state", NULL };
static const char *const BLOCK_OPS[] = { "first", "any", "all", "none", "reduce", NULL };
static const char *const ASSIGN_OPS[] = {
  "=", "+=", "-=", "*=", "/=", ".=", "%=", "**=", "||=", "&&=", "//=",
  "x=", "|=", "&=", "^=", "<<=", ">>=", NULL
};
static const char *const LIST_END_OPS[] = { ";", ")", "}", "]", ":", NULL };
/* binop_after_word?: an operator right after a word ends the call. */
static const char *const WORD_ENDING_OPS[] = {
  "==", "!=", "<", ">", "<=", ">=", "<=>", "+", "*", "/", ".", "||", "&&", "//", "?",
  "=~", "**", "|", "^", ">>", "<<", NULL
};

static mrb_bool
builtin_word(mrb_value w)
{
  return str_in(w, LIST_OPS) || str_in(w, NAMED_UNARY) || str_in(w, OTHER_BUILTINS);
}

static mrb_value
tok_at(ppism_lrama_state *p, mrb_int i)
{
  if (i >= p->len) i = p->len - 1;
  return mrb_ary_ref(p->mrb, p->tokens, i);
}

static mrb_bool
tok_type(ppism_lrama_state *p, mrb_value tok, mrb_sym type)
{
  mrb_value t = mrb_ary_ref(p->mrb, tok, 0);
  return mrb_symbol_p(t) && mrb_symbol(t) == type;
}

static mrb_value
tok_val(ppism_lrama_state *p, mrb_value tok)
{
  return mrb_ary_ref(p->mrb, tok, 1);
}

static mrb_bool
tok_op(ppism_lrama_state *p, mrb_value tok, const char *op)
{
  return tok_type(p, tok, p->s_op) && str_is(tok_val(p, tok), op);
}

static mrb_bool
tok_word(ppism_lrama_state *p, mrb_value tok, const char *w)
{
  return tok_type(p, tok, p->s_ident) && str_is(tok_val(p, tok), w);
}

/* The token k places after the one being classified. */
static mrb_value
ahead(ppism_lrama_state *p, mrb_int k)
{
  return tok_at(p, p->pos + k);
}

/* DescentParser#list_end?: the token cannot start a list operator's argument. */
static mrb_bool
list_end(ppism_lrama_state *p, mrb_value tok)
{
  if (tok_type(p, tok, p->s_eof)) return TRUE;
  if (tok_type(p, tok, p->s_op)) return str_in(tok_val(p, tok), LIST_END_OPS);
  if (tok_type(p, tok, p->s_ident)) {
    return str_in(tok_val(p, tok), MODIFIERS) || str_in(tok_val(p, tok), LOW_OPS);
  }
  return FALSE;
}

static mrb_bool
binop_after_word(ppism_lrama_state *p)
{
  mrb_value t = ahead(p, 0);
  if (!tok_type(p, t, p->s_op)) return FALSE;
  if (str_in(tok_val(p, t), WORD_ENDING_OPS)) return TRUE;
  if (str_is(tok_val(p, t), "-")) {
    mrb_value n = ahead(p, 1);
    return !tok_type(p, n, p->s_num) && !tok_type(p, n, p->s_scalar);
  }
  return FALSE;
}

/* What parse_print takes as a filehandle word: STDERR and other all-caps. */
static mrb_bool
upper_word(mrb_value w)
{
  mrb_int i;
  if (RSTRING_LEN(w) == 0) return FALSE;
  for (i = 0; i < RSTRING_LEN(w); i++) {
    char c = RSTRING_PTR(w)[i];
    if (!((c >= 'A' && c <= 'Z') || c == '_')) return FALSE;
  }
  return TRUE;
}

static mrb_bool
term_start(ppism_lrama_state *p, mrb_value tok)
{
  return tok_type(p, tok, p->s_num) || tok_type(p, tok, p->s_str) || tok_type(p, tok, p->s_dstr) ||
         tok_type(p, tok, p->s_scalar) || tok_type(p, tok, p->s_array) ||
         tok_type(p, tok, p->s_hash) || tok_type(p, tok, p->s_qw);
}

static int
top(ppism_lrama_state *p)
{
  return p->depth > 0 ? p->brackets[p->depth - 1] : BK_NONE;
}

static void
open_bracket(ppism_lrama_state *p, int kind)
{
  if (p->depth >= PPISM_LRAMA_MAX_DEPTH) {
    p->error = TRUE;
    p->error_tok = p->last_tok;
    return;
  }
  p->brackets[p->depth++] = (unsigned char)kind;
}

static int
close_bracket(ppism_lrama_state *p)
{
  return p->depth > 0 ? p->brackets[--p->depth] : BK_NONE;
}

static mrb_bool
block_kind(int k)
{
  return k == BK_STMT || k == BK_DOSTMT || k == BK_EXPR || k == BK_BFN;
}

/* print's filehandle may stand right after print or print( */
static mrb_bool
after_print(ppism_lrama_state *p)
{
  return p->prev == PRINT || (p->prev == '(' && top(p) == BK_PRINTP);
}

static mrb_bool
after_blockop(ppism_lrama_state *p)
{
  return p->prev == BLOCKOP || (p->prev == '(' && top(p) == BK_BOPP);
}

static mrb_bool
after_sort(ppism_lrama_state *p)
{
  if (p->prev == BLOCKOP) return str_is(p->prev_val, "sort");
  return p->prev == '(' && top(p) == BK_BOPP && str_is(p->prev2_val, "sort");
}

/* `not` is the loose operator where the descent parser starts a whole
 * expression (parse_expr); anywhere else it is a term taking an assignment. */
static mrb_bool
low_position(ppism_lrama_state *p)
{
  if (p->stmt_start) return TRUE;
  switch (p->prev) {
  case 0: case OR: case AND: case XOR: case NOT: case RETURN:
  case IF: case UNLESS: case WHILE: case UNTIL: case FOR: case DOWHILE: case DOUNTIL:
  case '(': case '[': case ';':
  case ANON_LBRACE: case SUB_LBRACE: case SLICE_LBRACE: case DEREF_LBRACE: case FH_LBRACE:
    return TRUE;
  default:
    return FALSE;
  }
}

/* What a word means depends on where it stands, in the order the descent
 * parser asks: what the token before makes of it, then the statement words,
 * then the word operators (x, eq, ...) after a value, then parse_word. */
static int
classify_word(ppism_lrama_state *p, mrb_value w)
{
  mrb_value next = ahead(p, 0);

  if (p->prev == SUBDEF || p->prev == METHOD_KW) return NAME;
  if (p->prev == CLASS) {
    p->skip_version = TRUE;
    return CLASS_NAME;
  }
  if (p->prev == PACKAGE) {
    p->skip_version = TRUE;
    return PKG_NAME;
  }
  if (p->prev == ARROW) return METHNAME;
  if (p->prev == AMP || p->prev == REFAMP) return AMPNAME;
  if (p->prev == ISA) return ISACLASS;
  if (tok_op(p, next, "}")) {
    if (p->prev == SUB_LBRACE || (p->prev == '-' && p->prev2 == SUB_LBRACE)) return BAREKEY;
    if (p->prev == DEREF_LBRACE) return DEREF_NAME;
  }
  if ((p->prev == LAST || p->prev == NEXT || p->prev == REDO ||
       p->prev == XLAST || p->prev == XNEXT || p->prev == XREDO) &&
      !str_in(w, MODIFIERS) && !str_in(w, LOW_OPS)) {
    return LOOPLABEL;
  }
  if (after_print(p) && (str_is(w, "STDOUT") || str_is(w, "STDERR") || str_is(w, "STDIN") || upper_word(w)) &&
      !tok_op(p, next, "(") && !tok_op(p, next, ",") && !tok_op(p, next, "->") && !tok_op(p, next, ";")) {
    return FHWORD;
  }
  if (after_sort(p) && !tok_op(p, next, "->") && !tok_op(p, next, ",") && !builtin_word(w)) return SORTNAME;

  if (p->stmt_start) {
    if (tok_op(p, next, ":") && !builtin_word(w)) return LABEL;
    if (str_is(w, "defer") && tok_op(p, next, "{")) return DEFER;
    if (str_is(w, "class") && tok_type(p, next, p->s_ident)) return CLASS;
    if (str_is(w, "field") && (tok_type(p, next, p->s_scalar) || tok_type(p, next, p->s_array) ||
                               tok_type(p, next, p->s_hash))) {
      return FIELD;
    }
    if (str_is(w, "method") && tok_type(p, next, p->s_ident)) return METHOD_KW;
    if (str_is(w, "ADJUST") && tok_op(p, next, "{")) return ADJUST;
    if (str_is(w, "if")) return IF;
    if (str_is(w, "unless")) return UNLESS;
    if (str_is(w, "while")) return WHILE;
    if (str_is(w, "until")) return UNTIL;
    if (str_is(w, "for") || str_is(w, "foreach")) return FOR;
    if (str_is(w, "sub") && tok_type(p, next, p->s_ident)) return SUBDEF;
    if (str_is(w, "package")) return PACKAGE;
    if (str_is(w, "try") && tok_op(p, next, "{")) return TRY;
    if (str_is(w, "do") && tok_op(p, next, "{")) return DO_STMT;
    if (str_is(w, "return")) return RETURN;
    if (str_is(w, "last")) return LAST;
    if (str_is(w, "next")) return NEXT;
    if (str_is(w, "redo")) return REDO;
  }
  if (p->prev == '}') {
    if (p->closed == BK_DOSTMT && str_is(w, "while")) return DOWHILE;
    if (p->closed == BK_DOSTMT && str_is(w, "until")) return DOUNTIL;
    if (str_is(w, "elsif")) return ELSIF;
    if (str_is(w, "else")) return ELSE;
    if (str_is(w, "catch")) return CATCH;
    if (str_is(w, "finally")) return FINALLY;
  }
  if (p->value_end) {
    if (str_is(w, "eq") || str_is(w, "ne") || str_is(w, "cmp")) return EQOP;
    if (str_is(w, "lt") || str_is(w, "gt") || str_is(w, "le") || str_is(w, "ge")) return RELOP;
    if (str_is(w, "isa")) return ISA;
    if (str_is(w, "x")) return MULOP;
  }
  if (tok_op(p, next, "=>")) return FATWORD;
  if (str_is(w, "if")) return IF;
  if (str_is(w, "unless")) return UNLESS;
  if (str_is(w, "while")) return WHILE;
  if (str_is(w, "until")) return UNTIL;
  if (str_is(w, "for") || str_is(w, "foreach")) return FOR;
  if (str_is(w, "or")) return OR;
  if (str_is(w, "xor")) return XOR;
  if (str_is(w, "and")) return AND;
  if (str_is(w, "not")) return low_position(p) ? NOT : TNOT;
  if (str_is(w, "my")) return MY;
  if (str_is(w, "our")) return OUR;
  if (str_is(w, "state")) return STATE;
  if (str_is(w, "local")) return LOCAL;
  if (str_is(w, "sub")) return ANONSUB;
  if (str_is(w, "do") && tok_op(p, next, "{")) return DO;
  if (str_is(w, "eval") && tok_op(p, next, "{")) return EVAL;
  if (str_is(w, "map") || str_is(w, "grep") || str_is(w, "sort") ||
      (str_in(w, BLOCK_OPS) && tok_op(p, next, "{"))) {
    return tok_op(p, next, "(") ? BLOCKOP_P : BLOCKOP;
  }
  if (str_is(w, "print") || str_is(w, "say") || str_is(w, "printf")) {
    if (tok_op(p, next, "(")) return PRINT_P;
    return list_end(p, next) ? PRINT0 : PRINT;
  }
  if (str_is(w, "__PACKAGE__")) return PKGNAME;
  if (str_is(w, "__SUB__")) return SUBWORD;
  if (str_is(w, "return")) return list_end(p, next) ? XRETURN0 : XRETURN;
  if (str_is(w, "last")) return XLAST;
  if (str_is(w, "next")) return XNEXT;
  if (str_is(w, "redo")) return XREDO;
  if (tok_op(p, next, "->") && !builtin_word(w)) return CLASSWORD;
  if (tok_op(p, next, "(")) return FUNC;
  if (str_in(w, NAMED_UNARY)) {
    if (list_end(p, next) || tok_op(p, next, ",") || tok_op(p, next, "=") || tok_op(p, next, "?") ||
        binop_after_word(p)) {
      return WORD0;
    }
    return UNIOP;
  }
  return (list_end(p, next) || tok_op(p, next, "=") || tok_op(p, next, ",") || binop_after_word(p)) ? WORD0 : LISTOP;
}

/* '{' is a block, an anonymous hash or a subscript by what stands before
 * it, as the descent parser knows it from where it is. Pushes the kind. */
static int
classify_lbrace(ppism_lrama_state *p)
{
  int k;
  if (p->prev == SIGIL_A && p->prev2 == ARROW) {
    open_bracket(p, BK_SLICE);
    return SLICE_LBRACE;
  }
  if (p->prev == ARROW || p->prev == SCALAR ||
      ((p->prev == ']' || p->prev == '}') &&
       (p->closed == BK_SUBSCR || p->closed == BK_SUB || p->closed == BK_DEREF))) {
    open_bracket(p, BK_SUB);
    return SUB_LBRACE;
  }
  if (p->prev == ARRAY) {
    open_bracket(p, BK_HSLICE);
    return SUB_LBRACE;
  }
  if (p->prev == HASH) {
    open_bracket(p, BK_SLICE);
    return SLICE_LBRACE;
  }
  if (p->prev == SIGIL_S || p->prev == SIGIL_A || p->prev == SIGIL_H || p->prev == SIGIL_N || p->prev == AMP) {
    open_bracket(p, BK_DEREF);
    return DEREF_LBRACE;
  }
  if (after_print(p)) {
    open_bracket(p, BK_FH);
    return FH_LBRACE;
  }
  if (after_blockop(p)) k = BK_BFN;
  else if (p->prev == DO || p->prev == EVAL || p->prev == ANONSUB) k = BK_EXPR;
  else if (p->prev == DO_STMT) k = BK_DOSTMT;
  else if (p->prev == ELSE || p->prev == TRY || p->prev == FINALLY || p->prev == NAME || p->prev == PKG_NAME ||
           p->prev == DEFER || p->prev == ADJUST || p->prev == CLASS_NAME || p->prev == ATTR) {
    k = BK_STMT;
  }
  else if (p->prev == ')') k = p->closed == BK_SIGANON ? BK_EXPR : BK_STMT;
  else if (p->stmt_start) k = BK_STMT;
  else {
    open_bracket(p, BK_ANON);
    return ANON_LBRACE;
  }
  open_bracket(p, k);
  return '{';
}

static int
classify_lparen(ppism_lrama_state *p)
{
  switch (p->prev) {
  case MY: case OUR: case STATE: case LOCAL:
    open_bracket(p, BK_DECL);
    return DECL_LPAREN;
  case NAME: case ANONSUB:
    open_bracket(p, p->prev == ANONSUB ? BK_SIGANON : BK_SIGNAMED);
    p->sig_state = SIG_PARAMS;
    p->sig_depth = p->depth;
    p->sig_after_var = FALSE;
    return SIG_LPAREN;
  case PRINT_P:
    open_bracket(p, BK_PRINTP);
    return '(';
  case BLOCKOP_P:
    open_bracket(p, BK_BOPP);
    return '(';
  case FUNC: case METHNAME: case ARROW: case AMPNAME:
  case IF: case UNLESS: case WHILE: case UNTIL: case ELSIF: case FOR: case CATCH:
    open_bracket(p, BK_PAREN);
    return '(';
  default:
    open_bracket(p, p->value_end ? BK_PAREN : BK_GROUP);
    return '(';
  }
}

static int
classify_op(ppism_lrama_state *p, mrb_value v)
{
  if (str_in(v, ASSIGN_OPS)) return ASSIGN;
  if (str_is(v, ",") || str_is(v, "=>")) {
    /* After print's filehandle or sort's NAME the descent parser reads a
     * list, and a list cannot start with a comma. */
    if (p->prev == FHWORD || p->prev == SORTNAME || (p->prev == '}' && p->closed == BK_FH)) return BADTOK;
    return ',';
  }
  if (str_is(v, "||") || str_is(v, "//") || str_is(v, "^^")) return OROR;
  if (str_is(v, "&&")) return ANDAND;
  if (str_is(v, "|") || str_is(v, "^")) return BITOR;
  if (str_is(v, "&")) {
    if (p->prev == REF) return REFAMP;
    return p->value_end ? BITAND : AMP;
  }
  if (str_is(v, "%")) return p->value_end ? MULOP : SIGIL_H;
  if (str_is(v, "$")) return SIGIL_S;
  if (str_is(v, "@")) return SIGIL_A;
  if (str_is(v, "$#")) return SIGIL_N;
  if (str_is(v, "==") || str_is(v, "!=") || str_is(v, "<=>")) return EQOP;
  if (str_is(v, "<") || str_is(v, ">") || str_is(v, "<=") || str_is(v, ">=")) return RELOP;
  if (str_is(v, "<<") || str_is(v, ">>")) return SHIFTOP;
  if (str_is(v, ".")) return CONCAT;
  if (str_is(v, "*") || str_is(v, "/")) return MULOP;
  if (str_is(v, "**")) return POW;
  if (str_is(v, "++")) return INC;
  if (str_is(v, "--")) return DEC;
  if (str_is(v, "=~") || str_is(v, "!~")) return BIND;
  if (str_is(v, "..")) return DOTDOT;
  if (str_is(v, "...")) return p->stmt_start ? YADA : DOTDOT;
  if (str_is(v, "->")) return ARROW;
  if (str_is(v, "@*") || str_is(v, "%*") || str_is(v, "$*")) return DEREF_STAR;
  if (str_is(v, "\\")) return REF;
  if (str_is(v, "{")) return classify_lbrace(p);
  if (str_is(v, "(")) return classify_lparen(p);
  if (str_is(v, "[")) {
    mrb_bool subscript = p->prev == SCALAR || p->prev == ARROW ||
      ((p->prev == ']' || p->prev == '}') &&
       (p->closed == BK_SUBSCR || p->closed == BK_SUB || p->closed == BK_DEREF));
    open_bracket(p, subscript ? BK_SUBSCR : BK_SQ);
    return '[';
  }
  if (str_is(v, ")")) {
    p->closed = close_bracket(p);
    if (p->closed == BK_SIGANON || p->closed == BK_SIGNAMED) p->sig_state = SIG_NONE;
    if (p->closed == BK_GROUP && tok_word(p, ahead(p, 0), "x")) return RPAREN_X;
    return ')';
  }
  if (str_is(v, "]") || str_is(v, "}")) {
    p->closed = close_bracket(p);
    return (unsigned char)RSTRING_PTR(v)[0];
  }
  if (RSTRING_LEN(v) == 1 && strchr(";?:+-!~", RSTRING_PTR(v)[0])) {
    return (unsigned char)RSTRING_PTR(v)[0];
  }
  return BADTOK;
}

/* A double-quoted use parent name counts when it has nothing to
 * interpolate: no $ and no @ in it. */
static int
plain_dstr_has_sigil(mrb_value str)
{
  mrb_int i;
  for (i = 0; i < RSTRING_LEN(str); i++) {
    char c = RSTRING_PTR(str)[i];
    if (c == '$' || c == '@') return 1;
  }
  return 0;
}

/* use/no only change pragmas, so the descent parser drops the statement;
 * use parent/base becomes [:use_parent, names, line] and use/no integer a
 * pragma. Returns USE_PARENT or PRAGMA with the node, or 0 once the
 * statement's tokens are skipped. */
static int
read_use(ppism_lrama_state *p, YYSTYPE *lval, int line, mrb_bool on)
{
  mrb_value names = mrb_nil_value();
  mrb_value t = ahead(p, 0);
  /* use/no integer is kept as [:pragma, "integer", on, line]; its ';'
   * stays for the statement list. */
  if (tok_word(p, t, "integer")) {
    p->pos++;
    lval->node = nd(p, line, "pragma", 2, mrb_str_new_cstr(p->mrb, "integer"), mrb_bool_value(on));
    return PRAGMA;
  }
  if (tok_word(p, t, "parent") || tok_word(p, t, "base")) {
    names = ary(p);
    p->pos++;
  }
  while (p->pos < p->len) {
    mrb_int i;
    t = tok_at(p, p->pos);
    if (tok_type(p, t, p->s_eof)) break;
    p->pos++;
    if (tok_op(p, t, ";")) break;
    if (mrb_nil_p(names)) continue;
    if ((tok_type(p, t, p->s_str) || (tok_type(p, t, p->s_dstr) && !plain_dstr_has_sigil(tok_val(p, t)))) &&
        !(RSTRING_LEN(tok_val(p, t)) > 0 && RSTRING_PTR(tok_val(p, t))[0] == '-')) {
      push(p, names, tok_val(p, t));
    }
    else if (tok_type(p, t, p->s_qw)) {
      mrb_value words = tok_val(p, t);
      for (i = 0; i < RARRAY_LEN(words); i++) {
        mrb_value w = mrb_ary_ref(p->mrb, words, i);
        if (!(RSTRING_LEN(w) > 0 && RSTRING_PTR(w)[0] == '-')) push(p, names, w);
      }
    }
  }
  if (mrb_nil_p(names)) return 0;
  lval->node = nd(p, line, "use_parent", 1, names);
  return USE_PARENT;
}

static mrb_bool
sig_name(ppism_lrama_state *p, mrb_value name)
{
  char c;
  (void)p;
  if (!mrb_string_p(name) || RSTRING_LEN(name) == 0) return FALSE;
  c = RSTRING_PTR(name)[0];
  return c == '_' || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

/* Inside a signature's parentheses the descent parser takes the variables
 * and the defaults after = or //=, and steps over everything else (a
 * prototype such as ($$) or the commas). Returns the kind, or 0 to drop. */
static int
signature_token(ppism_lrama_state *p, mrb_value tok)
{
  /* A list operator without parentheses takes the commas after it, as in
   * descent; the default then runs to the closing parenthesis. */
  if (p->sig_state == SIG_LISTOP) return -1;
  if (p->sig_state == SIG_DEFAULT) {
    if (tok_type(p, tok, p->s_ident) && str_in(tok_val(p, tok), LIST_OPS) && !tok_op(p, ahead(p, 0), "(")) {
      p->sig_state = SIG_LISTOP;
      return -1;
    }
    if (tok_op(p, tok, ",")) {
      p->sig_state = SIG_PARAMS;
      p->sig_after_var = FALSE;
      return 0;
    }
    return -1;
  }
  if (tok_op(p, tok, ")")) return -1;
  /* $; of a prototype like ($;$) lexes as a special variable: only a
   * named variable is a parameter. */
  if ((tok_type(p, tok, p->s_scalar) || tok_type(p, tok, p->s_array) || tok_type(p, tok, p->s_hash))
      && sig_name(p, tok_val(p, tok))) {
    p->sig_after_var = TRUE;
    return SIGVAR;
  }
  if (p->sig_after_var && (tok_op(p, tok, "=") || tok_op(p, tok, "//="))) {
    p->sig_state = SIG_DEFAULT;
    return SIGDEF;
  }
  p->sig_after_var = FALSE;
  return 0;
}

/* Remember a token made up by yylex (no raw token behind it). */
static int
made_up(ppism_lrama_state *p, int kind)
{
  p->prev2 = p->prev;
  p->prev2_val = p->prev_val;
  p->prev = kind;
  p->prev_val = mrb_nil_value();
  p->value_end = FALSE;
  return kind;
}

/* `:name` or `:name(arg)` after a class name or a field variable, read as
 * one ATTR token valued [name, arg or nil]. parse_class takes the one token
 * inside the parentheses; parse_field steps over all of them. */
static int
read_attr(ppism_lrama_state *p, YYSTYPE *lval)
{
  mrb_value name = tok_val(p, ahead(p, 0));
  mrb_value arg = mrb_nil_value();
  if (tok_type(p, ahead(p, 0), p->s_eof)) return ':';
  p->pos++;
  if (tok_op(p, ahead(p, 0), "(")) {
    p->pos++;
    if (!tok_op(p, ahead(p, 0), ")")) arg = tok_val(p, ahead(p, 0));
    while (!tok_type(p, ahead(p, 0), p->s_eof)) {
      mrb_value t = ahead(p, 0);
      p->pos++;
      if (tok_op(p, t, ")")) break;
    }
  }
  lval->node = pair(p, name, arg);
  p->stmt_start = FALSE;
  return made_up(p, ATTR);
}

static int
yylex(YYSTYPE *lval, YYLTYPE *lloc, ppism_lrama_state *p)
{
  mrb_value tok, val;
  mrb_int idx;
  int line, kind;

  for (;;) {
    idx = p->pos < p->len ? p->pos : p->len - 1;
    tok = tok_at(p, idx);
    val = tok_val(p, tok);
    line = (int)mrb_integer(mrb_ary_ref(p->mrb, tok, 2));
    p->last_tok = idx;
    lloc->first_line = lloc->last_line = line;
    lloc->first_column = lloc->last_column = 0;
    lval->node = val;

    /* The end of a statement-form class, before the word that ends it. */
    if (p->depth == 0 &&
        ((p->class_open && (tok_type(p, tok, p->s_eof) ||
                            (p->stmt_start && (tok_word(p, tok, "class") || tok_word(p, tok, "package"))))) ||
         (tok_type(p, tok, p->s_eof) && (p->prev == CLASS_NAME || (p->prev == ATTR && p->class_attrs))))) {
      p->class_open = FALSE;
      return made_up(p, tok_type(p, tok, p->s_eof) ? CLASS_END : CLASS_END_KW);
    }
    if (tok_type(p, tok, p->s_eof)) return YYEOF;
    p->pos++;

    /* package NAME VERSION: the version is dropped. */
    if (p->skip_version && (tok_type(p, tok, p->s_num) || tok_type(p, tok, p->s_str))) continue;
    p->skip_version = FALSE;

    if (p->attr_mode && tok_op(p, tok, ":")) {
      p->class_attrs = p->attr_mode == 1;
      return read_attr(p, lval);
    }
    p->attr_mode = 0;

    /* my sub f {...}: a lexical sub is just a sub here. */
    if (p->stmt_start && tok_type(p, tok, p->s_ident) && str_in(val, DECLARATORS) &&
        tok_word(p, ahead(p, 0), "sub") && tok_type(p, ahead(p, 1), p->s_ident)) {
      continue;
    }

    if (p->stmt_start && tok_type(p, tok, p->s_ident) && (str_is(val, "use") || str_is(val, "no"))) {
      kind = read_use(p, lval, line, str_is(val, "use"));
      if (kind == 0) continue;
      p->prev2 = p->prev;
      p->prev2_val = p->prev_val;
      p->prev = kind;
      p->prev_val = mrb_nil_value();
      p->value_end = FALSE;
      return kind;
    }

    kind = -1;
    if (p->sig_state != SIG_NONE && p->depth == p->sig_depth) {
      kind = signature_token(p, tok);
      if (kind == 0) continue;
      if (kind == SIGVAR) lval->node = tok;
    }
    break;
  }

  if (kind != -1) {
    /* SIGVAR or SIGDEF */
  }
  else if (tok_type(p, tok, p->s_num)) kind = NUM;
  else if (tok_type(p, tok, p->s_str)) kind = STR;
  else if (tok_type(p, tok, p->s_dstr) || tok_type(p, tok, p->s_match) || tok_type(p, tok, p->s_qr) ||
           tok_type(p, tok, p->s_subst) || tok_type(p, tok, p->s_trans) || tok_type(p, tok, p->s_readline)) {
    kind = TERMNODE;
    lval->node = mrb_ary_ref(p->mrb, p->leaf_nodes, idx);
  }
  else if (tok_type(p, tok, p->s_scalar)) {
    kind = (after_print(p) && term_start(p, ahead(p, 0))) ? FHSCALAR : SCALAR;
  }
  else if (tok_type(p, tok, p->s_array)) kind = ARRAY;
  else if (tok_type(p, tok, p->s_hash)) kind = HASH;
  else if (tok_type(p, tok, p->s_arylen)) kind = ARYLEN;
  else if (tok_type(p, tok, p->s_qw)) kind = QW;
  else if (tok_type(p, tok, p->s_ident)) kind = classify_word(p, val);
  else if (tok_type(p, tok, p->s_op)) kind = classify_op(p, val);
  else kind = BADTOK;

  switch (kind) {
  case NUM: case STR: case TERMNODE: case SCALAR: case ARRAY: case HASH: case ARYLEN: case QW:
  case ')': case RPAREN_X: case ']':
  case METHNAME: case AMPNAME: case PKGNAME: case SUBWORD: case DEREF_STAR: case ISACLASS:
    p->value_end = TRUE;
    break;
  case '}':
    p->value_end = p->closed == BK_SUB || p->closed == BK_SLICE || p->closed == BK_HSLICE || p->closed == BK_DEREF ||
                   p->closed == BK_ANON || p->closed == BK_EXPR;
    break;
  case INC: case DEC:
    /* a postfix ++ keeps the value before it a value; a prefix one is
     * followed by a term anyway, so leaving the flag alone is right for both */
    break;
  default:
    p->value_end = FALSE;
  }
  switch (kind) {
  case ';': p->stmt_start = p->depth == 0 || block_kind(top(p)); break;
  case '{': p->stmt_start = TRUE; break;
  case '}': p->stmt_start = p->closed == BK_STMT; break;
  case ':': p->stmt_start = p->prev == LABEL; break;
  default: p->stmt_start = FALSE;
  }
  if (kind == ';' && (p->prev == CLASS_NAME || (p->prev == ATTR && p->class_attrs))) p->class_open = TRUE;
  if (kind == CLASS_NAME) p->attr_mode = 1;
  if (p->prev == FIELD && (kind == SCALAR || kind == ARRAY || kind == HASH)) p->attr_mode = 2;
  p->prev2 = p->prev;
  p->prev2_val = p->prev_val;
  p->prev = kind;
  p->prev_val = val;
  return kind;
}

/* Only record the error: raising here would longjmp over yyparse and leak
 * its stack. ppism_lrama.c raises Ppism::ParseError once yyparse returns. */
static void
yyerror(YYLTYPE *lloc, ppism_lrama_state *p, const char *msg)
{
  (void)lloc;
  (void)msg;
  if (p->error) return;
  p->error = TRUE;
  p->error_tok = p->last_tok;
}

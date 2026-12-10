/*
 * The Perl subset grammar for Lrama (the :lrama strategy).
 * Regenerate perl_lrama.c with `rake generate:lrama`.
 *
 * It builds the same tree as DescentParser (mrblib/20_descent_parser.rb).
 * Where the hand-written parser decides by looking at the next token or at
 * where a word stands, yylex does the same and hands the grammar a different
 * terminal, the way Perl's own toke.c feeds perly.y. That keeps the grammar
 * free of conflicts without bending the tree.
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
static mrb_value qw_list(ppism_lrama_state *p, mrb_value words, int line);
static mrb_value modifier(ppism_lrama_state *p, const char *kw, mrb_value stmt, mrb_value cond, int line);
}

%define api.pure
%locations
%parse-param {ppism_lrama_state *p}
%lex-param {ppism_lrama_state *p}

/* Terms. DSTR arrives already turned into a node (see ppism_lrama.c). */
%token <node> NUM STR DSTR SCALAR ARRAY HASH ARYLEN QW
/* Words, sorted by yylex from what follows them:
 * FUNC is followed by '(', WORD0 by the end of a list (no arguments),
 * UNIOP is a named unary operator with its one argument, LISTOP takes a list.
 * NAME is the word after `sub`. */
%token <node> FUNC WORD0 UNIOP LISTOP NAME
%token <node> ASSIGN OROR ANDAND EQOP RELOP CONCAT MULOP POW INC DEC DOTDOT
/* Statement words: only at the start of a statement (ELSIF/ELSE after '}'). */
%token <node> IF UNLESS WHILE UNTIL FOR SUB RETURN LAST NEXT ELSIF ELSE
/* The same words after a statement are modifiers. */
%token <node> MOD_IF MOD_UNLESS MOD_WHILE MOD_UNTIL MOD_FOR
%token <node> MY OR XOR AND NOT
%token <node> '+' '-' '!'
/* An operator the subset does not have yet (->, =~, ::, ...). No rule uses
 * it, so it is always a syntax error, as in the descent parser. */
%token BADTOK

%type <node> body stmts block simple base compound cond elsifs else_opt
%type <node> foreach_list opt_expr lowexpr comma items expr term primary
%type <node> myvar myvars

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
%left EQOP
%left RELOP
%nonassoc UNIOP
%left '+' '-' CONCAT
%left MULOP
%right '!' UMINUS
%right POW
%nonassoc INC DEC

%%

program
  : body { p->result = nd(p, 1, "block", 1, $1); }
  ;

/* A simple statement needs its ';' unless it is the last one in the block. */
body
  : stmts
  | stmts simple { $$ = push(p, $1, $2); }
  ;

stmts
  : %empty { $$ = ary(p); }
  | stmts ';'
  | stmts compound { $$ = push(p, $1, $2); }
  | stmts simple ';' { $$ = push(p, $1, $2); }
  ;

block
  : '{' body '}' { $$ = nd(p, @1.first_line, "block", 1, $2); }
  ;

simple
  : base
  | simple MOD_IF lowexpr { $$ = modifier(p, "if", $1, $3, @2.first_line); }
  | simple MOD_UNLESS lowexpr { $$ = modifier(p, "unless", $1, $3, @2.first_line); }
  | simple MOD_WHILE lowexpr { $$ = modifier(p, "while", $1, $3, @2.first_line); }
  | simple MOD_UNTIL lowexpr { $$ = modifier(p, "until", $1, $3, @2.first_line); }
  | simple MOD_FOR lowexpr { $$ = modifier(p, "for", $1, $3, @2.first_line); }
  ;

base
  : lowexpr
  | RETURN { $$ = nd(p, @1.first_line, "return", 1, mrb_nil_value()); }
  | RETURN lowexpr { $$ = nd(p, @1.first_line, "return", 1, $2); }
  | LAST { $$ = nd(p, @1.first_line, "last", 0); }
  | NEXT { $$ = nd(p, @1.first_line, "next", 0); }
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
  | UNTIL cond block
      {
        $$ = nd(p, @1.first_line, "while", 2, nd(p, @1.first_line, "not", 1, $2), $3);
      }
  | FOR MY myvar foreach_list block
      {
        mrb_value var = nd(p, @1.first_line, "my", 1, one(p, $3));
        $$ = nd(p, @1.first_line, "foreach", 3, var, $4, $5);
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
  | SUB NAME block { $$ = nd(p, @1.first_line, "sub", 2, $2, $3); }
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
  | '-' expr %prec UMINUS { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  | '+' expr %prec UMINUS { $$ = $2; }
  | expr MULOP expr { $$ = nd(p, @2.first_line, "binop", 3, $2, $1, $3); }
  | expr '+' expr { $$ = nd(p, @2.first_line, "binop", 3, $2, $1, $3); }
  | expr '-' expr { $$ = nd(p, @2.first_line, "binop", 3, $2, $1, $3); }
  | expr CONCAT expr { $$ = nd(p, @2.first_line, "binop", 3, $2, $1, $3); }
  | expr RELOP expr { $$ = nd(p, @2.first_line, "binop", 3, $2, $1, $3); }
  | expr EQOP expr { $$ = nd(p, @2.first_line, "binop", 3, $2, $1, $3); }
  | expr ANDAND expr { $$ = nd(p, @2.first_line, "and", 2, $1, $3); }
  | expr OROR expr { $$ = nd(p, @2.first_line, "or", 2, $1, $3); }
  | expr DOTDOT expr { $$ = nd(p, @1.first_line, "range", 2, $1, $3); }
  | expr '?' expr ':' expr { $$ = nd(p, @1.first_line, "cond", 3, $1, $3, $5); }
  | expr ASSIGN expr { $$ = nd(p, @1.first_line, "assign", 3, $2, $1, $3); }
  /* Calls whose arguments run to the right end like an operand. They stand
   * here, not in primary, so that no ** or ++ can attach to the call itself:
   * the arguments take those, as in the descent parser. */
  | LISTOP comma { $$ = nd(p, @1.first_line, "call", 2, $1, list_items(p, $2)); }
  | UNIOP expr %prec UNIOP { $$ = nd(p, @1.first_line, "call", 2, $1, one(p, $2)); }
  ;

/* Only one postfix ++/-- and only on a primary, as in parse_incdec. */
term
  : primary
  | primary INC { $$ = nd(p, @1.first_line, "postfix", 2, $2, $1); }
  | primary DEC { $$ = nd(p, @1.first_line, "postfix", 2, $2, $1); }
  | INC term { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  | DEC term { $$ = nd(p, @1.first_line, "unop", 2, $1, $2); }
  ;

primary
  : NUM { $$ = nd(p, @1.first_line, "num", 1, $1); }
  | STR { $$ = nd(p, @1.first_line, "str", 1, $1); }
  | DSTR
  | SCALAR { $$ = nd(p, @1.first_line, "sv", 1, $1); }
  | SCALAR '[' lowexpr ']' { $$ = nd(p, @1.first_line, "elem", 2, $1, $3); }
  | ARRAY { $$ = nd(p, @1.first_line, "av", 1, $1); }
  | ARYLEN { $$ = nd(p, @1.first_line, "arylen", 1, $1); }
  | QW { $$ = qw_list(p, $1, @1.first_line); }
  | '(' ')' { $$ = nd(p, @1.first_line, "list", 1, ary(p)); }
  | '(' lowexpr ')'
      {
        /* Parens make a list only when Perl would see one: see parse_paren. */
        if (is(p, $2, "range")) $$ = nd(p, @1.first_line, "list", 1, one(p, $2));
        else $$ = $2;
      }
  | FUNC '(' ')' { $$ = nd(p, @1.first_line, "call", 2, $1, ary(p)); }
  | FUNC '(' lowexpr ')' { $$ = nd(p, @1.first_line, "call", 2, $1, list_items(p, $3)); }
  | WORD0 { $$ = nd(p, @1.first_line, "call", 2, $1, ary(p)); }
  | MY myvar { $$ = nd(p, @1.first_line, "my", 1, one(p, $2)); }
  | MY '(' myvars ')' { $$ = nd(p, @1.first_line, "mylist", 1, $3); }
  ;

myvar
  : SCALAR { $$ = nd(p, @1.first_line, "sv", 1, $1); }
  | ARRAY { $$ = nd(p, @1.first_line, "av", 1, $1); }
  | HASH { $$ = nd(p, @1.first_line, "hv", 1, $1); }
  ;

/* The commas between the variables are optional, as in parse_my. */
myvars
  : %empty { $$ = ary(p); }
  | myvars myvar { $$ = push(p, $1, $2); }
  | myvars myvar ',' { $$ = push(p, $1, $2); }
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

/* ---- tokens ---------------------------------------------------------- */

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

static const char *const MODIFIERS[] = { "if", "unless", "while", "until", "for", "foreach", NULL };
static const char *const LOW_OPS[] = { "or", "and", "not", "xor", NULL };
static const char *const NAMED_UNARY[] = {
  "shift", "pop", "scalar", "defined", "length", "lc", "uc", "int", "abs", "sqrt", "chr", "ord",
  "keys", "values", "exists", "delete", "reverse", "sort", "undef", NULL
};
static const char *const ASSIGN_OPS[] = { "=", "+=", "-=", "*=", "/=", ".=", "%=", "**=", "||=", "&&=", NULL };
static const char *const LIST_END_OPS[] = { ";", ")", "}", "]", NULL };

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

/* What a word means depends on where it stands, as in the descent parser:
 * statement words only open a statement, the word operators (x, eq, ...)
 * only follow a value, and a plain word is a call whose argument style is
 * told by the next token. */
static int
classify_word(ppism_lrama_state *p, mrb_value w, mrb_value next)
{
  if (p->after_sub) return NAME;
  if (p->stmt_start) {
    if (str_is(w, "if")) return IF;
    if (str_is(w, "unless")) return UNLESS;
    if (str_is(w, "while")) return WHILE;
    if (str_is(w, "until")) return UNTIL;
    if (str_is(w, "for") || str_is(w, "foreach")) return FOR;
    if (str_is(w, "sub")) return SUB;
    if (str_is(w, "return")) return RETURN;
    if (str_is(w, "last")) return LAST;
    if (str_is(w, "next")) return NEXT;
    if (p->after_rbrace && str_is(w, "elsif")) return ELSIF;
    if (p->after_rbrace && str_is(w, "else")) return ELSE;
  }
  else {
    if (str_is(w, "if")) return MOD_IF;
    if (str_is(w, "unless")) return MOD_UNLESS;
    if (str_is(w, "while")) return MOD_WHILE;
    if (str_is(w, "until")) return MOD_UNTIL;
    if (str_is(w, "for") || str_is(w, "foreach")) return MOD_FOR;
  }
  if (str_is(w, "or")) return OR;
  if (str_is(w, "xor")) return XOR;
  if (str_is(w, "and")) return AND;
  if (str_is(w, "not")) return NOT;
  if (str_is(w, "my")) return MY;
  if (p->value_end) {
    if (str_is(w, "eq") || str_is(w, "ne") || str_is(w, "cmp")) return EQOP;
    if (str_is(w, "lt") || str_is(w, "gt") || str_is(w, "le") || str_is(w, "ge")) return RELOP;
    if (str_is(w, "x")) return MULOP;
  }
  if (tok_op(p, next, "(")) return FUNC;
  if (str_in(w, NAMED_UNARY)) {
    return (list_end(p, next) || tok_op(p, next, ",")) ? WORD0 : UNIOP;
  }
  return list_end(p, next) ? WORD0 : LISTOP;
}

static int
classify_op(mrb_value v)
{
  if (str_in(v, ASSIGN_OPS)) return ASSIGN;
  if (str_is(v, ",") || str_is(v, "=>")) return ',';
  if (str_is(v, "||")) return OROR;
  if (str_is(v, "&&")) return ANDAND;
  if (str_is(v, "==") || str_is(v, "!=") || str_is(v, "<=>")) return EQOP;
  if (str_is(v, "<") || str_is(v, ">") || str_is(v, "<=") || str_is(v, ">=")) return RELOP;
  if (str_is(v, ".")) return CONCAT;
  if (str_is(v, "*") || str_is(v, "/") || str_is(v, "%")) return MULOP;
  if (str_is(v, "**")) return POW;
  if (str_is(v, "++")) return INC;
  if (str_is(v, "--")) return DEC;
  if (str_is(v, "..")) return DOTDOT;
  if (RSTRING_LEN(v) == 1 && strchr(";(){}[]?:+-!", RSTRING_PTR(v)[0])) {
    return (unsigned char)RSTRING_PTR(v)[0];
  }
  return BADTOK;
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
    if (tok_type(p, tok, p->s_eof)) return YYEOF;
    p->pos++;

    /* use/no only change pragmas, so the descent parser drops the whole
     * statement; drop its tokens here, before the grammar sees them. */
    if (p->stmt_start && tok_type(p, tok, p->s_ident) && (str_is(val, "use") || str_is(val, "no"))) {
      while (p->pos < p->len) {
        mrb_value t = tok_at(p, p->pos);
        if (tok_type(p, t, p->s_eof)) break;
        p->pos++;
        if (tok_op(p, t, ";")) break;
      }
      continue;
    }
    break;
  }

  if (tok_type(p, tok, p->s_num)) kind = NUM;
  else if (tok_type(p, tok, p->s_str)) kind = STR;
  else if (tok_type(p, tok, p->s_dstr)) {
    kind = DSTR;
    lval->node = mrb_ary_ref(p->mrb, p->dstr_nodes, idx);
  }
  else if (tok_type(p, tok, p->s_scalar)) kind = SCALAR;
  else if (tok_type(p, tok, p->s_array)) kind = ARRAY;
  else if (tok_type(p, tok, p->s_hash)) kind = HASH;
  else if (tok_type(p, tok, p->s_arylen)) kind = ARYLEN;
  else if (tok_type(p, tok, p->s_qw)) kind = QW;
  else if (tok_type(p, tok, p->s_ident)) kind = classify_word(p, val, tok_at(p, p->pos));
  else if (tok_type(p, tok, p->s_op)) kind = classify_op(val);
  else kind = BADTOK;

  switch (kind) {
  case NUM: case STR: case DSTR: case SCALAR: case ARRAY: case HASH: case ARYLEN: case QW:
  case ')': case ']':
    p->value_end = TRUE;
    break;
  case INC: case DEC:
    /* a postfix ++ keeps the value before it a value; a prefix one is
     * followed by a term anyway, so leaving the flag alone is right for both */
    break;
  default:
    p->value_end = FALSE;
  }
  p->stmt_start = (kind == ';' || kind == '{' || kind == '}');
  p->after_rbrace = (kind == '}');
  p->after_sub = (kind == SUB);
  return kind;
}

/* Only record the error: raising here would longjmp over yyparse and leak
 * its stack. ppism_lrama.c raises Ppism::ParseError once yyparse returns. */
static void
yyerror(YYLTYPE *lloc, ppism_lrama_state *p, const char *msg)
{
  (void)lloc;
  (void)msg;
  p->error = TRUE;
  p->error_tok = p->last_tok;
}

#ifndef PPISM_LRAMA_H
#define PPISM_LRAMA_H

#include <mruby.h>

/* Everything one parse needs, handed to yyparse/yylex through
 * %parse-param / %lex-param so the generated parser keeps no globals. */
typedef struct ppism_lrama_state {
  mrb_state *mrb;
  mrb_value tokens;     /* Ppism::Lexer output: [[type, value, line], ...] */
  mrb_value dstr_nodes; /* Interpolation.parse results, indexed like tokens */
  mrb_value keep;       /* every value built during the parse, so GC sees it */
  int ai;               /* arena index to go back to after each new value */
  mrb_int pos;          /* next token to read */
  mrb_int len;
  mrb_value result;

  /* What came before, for the context-dependent words (see yylex). */
  mrb_bool stmt_start;
  mrb_bool after_rbrace;
  mrb_bool after_sub;
  mrb_bool value_end;

  /* Set by yyerror; the exception is raised once yyparse has returned. */
  mrb_bool error;
  mrb_int error_tok;    /* index of the token the parser stopped at */
  mrb_int last_tok;

  /* Token type symbols, interned once per parse. */
  mrb_sym s_num, s_str, s_dstr, s_scalar, s_array, s_hash, s_arylen, s_qw, s_ident, s_op, s_eof;
} ppism_lrama_state;

int ppism_lrama_yyparse(ppism_lrama_state *p);

#endif

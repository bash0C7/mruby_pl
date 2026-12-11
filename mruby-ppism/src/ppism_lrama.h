#ifndef PPISM_LRAMA_H
#define PPISM_LRAMA_H

#include <mruby.h>

/* How deep ( [ { may nest; deeper input is a parse error. */
#define PPISM_LRAMA_MAX_DEPTH 256

/* Everything one parse needs, handed to yyparse/yylex through
 * %parse-param / %lex-param so the generated parser keeps no globals. */
typedef struct ppism_lrama_state {
  mrb_state *mrb;
  mrb_value tokens;     /* Ppism::Lexer output: [[type, value, line], ...] */
  mrb_value leaf_nodes; /* finished nodes for string/regex tokens, indexed like tokens */
  mrb_value keep;       /* every value built during the parse, so GC sees it */
  int ai;               /* arena index to go back to after each new value */
  mrb_int pos;          /* next token to read */
  mrb_int len;
  mrb_value result;

  /* What came before, for the context-dependent tokens (see yylex). */
  int prev, prev2;      /* the last two token kinds handed to the parser */
  mrb_value prev_val, prev2_val; /* their raw token values (owned by tokens) */
  mrb_bool stmt_start;  /* the next token opens a statement */
  mrb_bool value_end;   /* the last token ended a term */
  int closed;           /* bracket kind the last ) ] } closed */
  mrb_bool skip_version; /* drop the version after `package NAME` */
  int attr_mode;        /* `:attr` may follow: 1 after class NAME, 2 after field $x */
  mrb_bool class_attrs; /* the last ATTR belongs to a class name */
  mrb_bool class_open;  /* inside `class NAME;`, which ends at class/package/EOF */

  /* The open brackets, each with the kind yylex decided for it. */
  unsigned char brackets[PPISM_LRAMA_MAX_DEPTH];
  int depth;

  /* Inside a sub signature: which part, and at what bracket depth. */
  int sig_state;
  int sig_depth;
  mrb_bool sig_after_var;

  /* Set by yyerror (or by yylex/actions); raised once yyparse has returned. */
  mrb_bool error;
  mrb_int error_tok;    /* index of the token the parser stopped at */
  mrb_int last_tok;

  /* Token type symbols, interned once per parse. */
  mrb_sym s_num, s_str, s_dstr, s_scalar, s_array, s_hash, s_arylen, s_qw, s_ident, s_op, s_eof;
  mrb_sym s_match, s_qr, s_subst, s_trans, s_readline;
} ppism_lrama_state;

int ppism_lrama_yyparse(ppism_lrama_state *p);

#endif

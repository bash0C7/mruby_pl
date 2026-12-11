/*
 * Ppism::LramaParser: the mruby face of the Lrama-generated parser
 * (perl_lrama.y -> perl_lrama.c). Only public mruby API is used, so the
 * same file builds for PicoRuby's mruby VM on iOS (MRB_INT64, MRB_NO_BOXING).
 */
#include <stdio.h>
#include <mruby.h>
#include <mruby/array.h>
#include <mruby/class.h>
#include <mruby/string.h>
#include <mruby/variable.h>
#include "ppism_lrama.h"

#define IV_TOKENS "@tokens"
/* Holds every value the parse builds; see keep() in perl_lrama.y. */
#define IV_KEEP "@__lrama_keep"

static mrb_value
lrama_initialize(mrb_state *mrb, mrb_value self)
{
  mrb_value tokens;
  mrb_get_args(mrb, "A", &tokens);
  mrb_iv_set(mrb, self, mrb_intern_lit(mrb, IV_TOKENS), tokens);
  return self;
}

static struct RClass *
ppism_module(mrb_state *mrb)
{
  return mrb_module_get(mrb, "Ppism");
}

static void
raise_parse_error(mrb_state *mrb, mrb_value message, mrb_value line)
{
  struct RClass *cls = mrb_class_get_under(mrb, ppism_module(mrb), "ParseError");
  mrb_value args[2];
  args[0] = message;
  args[1] = line;
  mrb_exc_raise(mrb, mrb_obj_new(mrb, cls, 2, args));
}

/* Strings and regex-like tokens become finished nodes here, before
 * yyparse: interpolation may raise ParseError, and an exception inside
 * yyparse would longjmp over the parser and leak its stack. Every token gets
 * read anyway (the descent parser also rejects a program whose string is
 * bad, maybe at another line).
 *
 * :dstr goes to Interpolation.parse. The regex tokens need
 * Interpolation.parse(raw, line, regex: true), and mrb_funcall cannot pass
 * keyword arguments, so they go through DescentParser#parse on a program of
 * that one token: the same shared code builds the same leaf. */
static mrb_value
leaf_nodes(mrb_state *mrb, ppism_lrama_state *p)
{
  struct RClass *ppism = ppism_module(mrb);
  struct RClass *interp = mrb_module_get_under(mrb, ppism, "Interpolation");
  struct RClass *descent = mrb_class_get_under(mrb, ppism, "DescentParser");
  mrb_value tokens = p->tokens;
  mrb_value nodes = mrb_ary_new_capa(mrb, RARRAY_LEN(tokens));
  mrb_int i;
  int ai;

  mrb_ary_push(mrb, p->keep, nodes);
  ai = mrb_gc_arena_save(mrb);
  for (i = 0; i < RARRAY_LEN(tokens); i++) {
    mrb_value tok = mrb_ary_ref(mrb, tokens, i);
    mrb_value type = mrb_ary_ref(mrb, tok, 0);
    mrb_value node = mrb_nil_value();
    if (mrb_symbol_p(type)) {
      mrb_sym t = mrb_symbol(type);
      if (t == p->s_dstr) {
        node = mrb_funcall(mrb, mrb_obj_value(interp), "parse", 2,
                           mrb_ary_ref(mrb, tok, 1), mrb_ary_ref(mrb, tok, 2));
      }
      else if (t == p->s_match || t == p->s_qr || t == p->s_subst || t == p->s_trans || t == p->s_readline) {
        mrb_value eof[3], two[2], prog, parser, tree;
        eof[0] = mrb_symbol_value(p->s_eof);
        eof[1] = mrb_nil_value();
        eof[2] = mrb_ary_ref(mrb, tok, 2);
        two[0] = tok;
        two[1] = mrb_ary_new_from_values(mrb, 3, eof);
        prog = mrb_ary_new_from_values(mrb, 2, two);
        parser = mrb_obj_new(mrb, descent, 1, &prog);
        tree = mrb_funcall(mrb, parser, "parse", 0);
        node = mrb_ary_ref(mrb, mrb_ary_ref(mrb, tree, 1), 0);
      }
    }
    mrb_ary_push(mrb, nodes, node);
    mrb_gc_arena_restore(mrb, ai);
  }
  return nodes;
}

static mrb_value
error_message(mrb_state *mrb, ppism_lrama_state *p)
{
  mrb_value tok = mrb_ary_ref(mrb, p->tokens, p->error_tok);
  mrb_value type = mrb_ary_ref(mrb, tok, 0);
  mrb_value msg;
  if (mrb_symbol_p(type) && mrb_symbol(type) == p->s_eof) {
    return mrb_str_new_lit(mrb, "unexpected end of input");
  }
  msg = mrb_str_new_lit(mrb, "unexpected '");
  mrb_str_concat(mrb, msg, mrb_obj_as_string(mrb, mrb_ary_ref(mrb, tok, 1)));
  mrb_str_cat_lit(mrb, msg, "'");
  return msg;
}

static mrb_value
lrama_parse(mrb_state *mrb, mrb_value self)
{
  ppism_lrama_state st;
  mrb_sym keep_sym = mrb_intern_lit(mrb, IV_KEEP);
  int status;

  st.mrb = mrb;
  st.tokens = mrb_iv_get(mrb, self, mrb_intern_lit(mrb, IV_TOKENS));
  if (!mrb_array_p(st.tokens) || RARRAY_LEN(st.tokens) == 0) {
    mrb_raise(mrb, E_ARGUMENT_ERROR, "tokens must end with an :eof token");
  }
  st.len = RARRAY_LEN(st.tokens);
  st.pos = 0;
  st.keep = mrb_ary_new(mrb);
  mrb_iv_set(mrb, self, keep_sym, st.keep);
  st.result = mrb_nil_value();
  st.prev = st.prev2 = 0;
  st.prev_val = st.prev2_val = mrb_nil_value();
  st.stmt_start = TRUE;
  st.value_end = FALSE;
  st.closed = 0;
  st.skip_version = FALSE;
  st.attr_mode = 0;
  st.class_attrs = FALSE;
  st.class_open = FALSE;
  st.depth = 0;
  st.sig_state = 0;
  st.sig_depth = 0;
  st.sig_after_var = FALSE;
  st.error = FALSE;
  st.error_tok = 0;
  st.last_tok = 0;
  st.s_num = mrb_intern_lit(mrb, "num");
  st.s_str = mrb_intern_lit(mrb, "str");
  st.s_dstr = mrb_intern_lit(mrb, "dstr");
  st.s_scalar = mrb_intern_lit(mrb, "scalar");
  st.s_array = mrb_intern_lit(mrb, "array");
  st.s_hash = mrb_intern_lit(mrb, "hash");
  st.s_arylen = mrb_intern_lit(mrb, "arylen");
  st.s_qw = mrb_intern_lit(mrb, "qw");
  st.s_ident = mrb_intern_lit(mrb, "ident");
  st.s_op = mrb_intern_lit(mrb, "op");
  st.s_eof = mrb_intern_lit(mrb, "eof");
  st.s_match = mrb_intern_lit(mrb, "match");
  st.s_qr = mrb_intern_lit(mrb, "qr");
  st.s_subst = mrb_intern_lit(mrb, "subst");
  st.s_trans = mrb_intern_lit(mrb, "trans");
  st.s_readline = mrb_intern_lit(mrb, "readline");
  st.leaf_nodes = leaf_nodes(mrb, &st);
  st.ai = mrb_gc_arena_save(mrb);

  status = ppism_lrama_yyparse(&st);

  /* Hand the tree to the arena before letting the rest of p->keep go, so
   * it stays alive until this method returns it. */
  mrb_gc_arena_restore(mrb, st.ai);
  mrb_gc_protect(mrb, st.result);
  mrb_iv_set(mrb, self, keep_sym, mrb_nil_value());
  if (status != 0 || st.error) {
    mrb_value tok = mrb_ary_ref(mrb, st.tokens, st.error_tok);
    raise_parse_error(mrb, error_message(mrb, &st), mrb_ary_ref(mrb, tok, 2));
  }
  return st.result;
}

void
mrb_picoruby_ppism_gem_init(mrb_state *mrb)
{
  /* The C part loads before the Ruby part (lib/ppism), so Ppism may not
   * exist yet; the Ruby part's `module Ppism` reopens this one. */
  struct RClass *ppism = mrb_define_module(mrb, "Ppism");
  struct RClass *cls = mrb_define_class_under(mrb, ppism, "LramaParser", mrb->object_class);
  mrb_define_method(mrb, cls, "initialize", lrama_initialize, MRB_ARGS_REQ(1));
  mrb_define_method(mrb, cls, "parse", lrama_parse, MRB_ARGS_NONE());
}

void
mrb_picoruby_ppism_gem_final(mrb_state *mrb)
{
  (void)mrb;
}

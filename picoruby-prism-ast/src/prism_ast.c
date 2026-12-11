/*
 * Prism.parse for mruby: runs mruby-compiler's prism over a String and
 * copies the tree into Ruby objects of the classes in mrblib/ and the
 * generated prism_ast_nodes.rb, then frees prism's arena.
 */
#include <mruby.h>
#include <mruby/array.h>
#include <mruby/class.h>
#include <mruby/data.h>
#include <mruby/error.h>
#include <mruby/string.h>
#include <mruby/variable.h>
#include "prism.h"

#if MRB_INT_BIT < 64
# error "picoruby-prism-ast packs a position (start << 32 | length) into one mrb_int, so it needs MRB_INT64"
#endif

/* Set by mruby-compiler's ccontext; prism's allocator (prism_xallocator.h)
   allocates through it, and Prism.parse can run before any compile has. */
extern MRC_THREAD_LOCAL mrb_state *global_mrb;

typedef struct {
  mrb_state *mrb;
  const pm_parser_t *parser;
  struct RClass *prism;
  mrb_value source;
} pa_ctx;

static mrb_value pa_node(pa_ctx *x, const pm_node_t *node);

/* Each value is made and stored under its own arena mark: the parent is
   already protected, so the arena stays one slot per level of nesting. */
#define PA_SET(x, obj, name, expr) do { \
  int pa_ai_ = mrb_gc_arena_save((x)->mrb); \
  mrb_value pa_v_ = (expr); \
  mrb_iv_set((x)->mrb, (obj), mrb_intern_lit((x)->mrb, name), pa_v_); \
  mrb_gc_arena_restore((x)->mrb, pa_ai_); \
} while (0)

static mrb_value
pa_location(pa_ctx *x, const pm_location_t *loc)
{
  return mrb_int_value(x->mrb, ((mrb_int) loc->start << 32) | (mrb_int) loc->length);
}

static mrb_value
pa_string(pa_ctx *x, const pm_string_t *s)
{
  return mrb_str_new(x->mrb, (const char *) pm_string_source(s), (mrb_int) pm_string_length(s));
}

static mrb_value
pa_constant(pa_ctx *x, pm_constant_id_t id)
{
  if (id == 0) return mrb_nil_value();
  const pm_constant_t *c = pm_parser_constant(x->parser, id);
  return mrb_symbol_value(mrb_intern(x->mrb, (const char *) pm_constant_start(c), pm_constant_length(c)));
}

static mrb_value
pa_constant_list(pa_ctx *x, const pm_constant_id_list_t *list)
{
  mrb_value ary = mrb_ary_new_capa(x->mrb, (mrb_int) list->size);
  for (size_t i = 0; i < list->size; i++) {
    mrb_ary_push(x->mrb, ary, pa_constant(x, list->ids[i]));
  }
  return ary;
}

static mrb_value
pa_node_list(pa_ctx *x, const pm_node_list_t *list)
{
  mrb_value ary = mrb_ary_new_capa(x->mrb, (mrb_int) list->size);
  int ai = mrb_gc_arena_save(x->mrb);
  for (size_t i = 0; i < list->size; i++) {
    mrb_ary_push(x->mrb, ary, pa_node(x, list->nodes[i]));
    mrb_gc_arena_restore(x->mrb, ai);
  }
  return ary;
}

static mrb_value
pa_integer(pa_ctx *x, const pm_integer_t *i)
{
  uint64_t u;
  if (i->values == NULL) {
    u = i->value;
  }
  else if (i->length <= 2) {
    u = (uint64_t) i->values[0] | (i->length == 2 ? (uint64_t) i->values[1] << 32 : 0);
  }
  else {
    u = UINT64_MAX;
  }
  /* -2**63 is the one value whose magnitude is past MRB_INT_MAX. */
  if (u > (uint64_t) MRB_INT_MAX + (i->negative ? 1 : 0)) {
    mrb_state *mrb = x->mrb;
    mrb_raise(mrb, E_RANGE_ERROR, "integer literal too big for mruby (no Bignum)");
  }
  if (i->negative) return mrb_int_value(x->mrb, (mrb_int) (0 - u));
  return mrb_int_value(x->mrb, (mrb_int) u);
}

#include "prism_ast_nodes.inc"

static mrb_value
pa_node(pa_ctx *x, const pm_node_t *node)
{
  if (node == NULL) return mrb_nil_value();
  mrb_state *mrb = x->mrb;
  const char *name = pa_class_name(PM_NODE_TYPE(node));
  if (name == NULL) {
    mrb_raisef(mrb, E_RUNTIME_ERROR, "unknown prism node type: %d", (int) PM_NODE_TYPE(node));
  }
  mrb_value obj = mrb_obj_new(mrb, mrb_class_get_under(mrb, x->prism, name), 0, NULL);
  PA_SET(x, obj, "@source", x->source);
  PA_SET(x, obj, "@location", pa_location(x, &node->location));
  PA_SET(x, obj, "@flags", mrb_int_value(mrb, (mrb_int) node->flags));
  pa_fields(x, node, obj);
  return obj;
}

static mrb_value
pa_diagnostics(pa_ctx *x, const pm_diagnostic_t *d, const char *klass)
{
  mrb_state *mrb = x->mrb;
  mrb_value ary = mrb_ary_new(mrb);
  struct RClass *c = mrb_class_get_under(mrb, x->prism, klass);
  int ai = mrb_gc_arena_save(mrb);
  for (; d != NULL; d = pm_diagnostic_next(d)) {
    mrb_value e = mrb_obj_new(mrb, c, 0, NULL);
    pm_location_t loc = pm_diagnostic_location(d);
    mrb_iv_set(mrb, e, mrb_intern_lit(mrb, "@message"), mrb_str_new_cstr(mrb, pm_diagnostic_message(d)));
    mrb_iv_set(mrb, e, mrb_intern_lit(mrb, "@source"), x->source);
    mrb_iv_set(mrb, e, mrb_intern_lit(mrb, "@location"), pa_location(x, &loc));
    mrb_ary_push(mrb, ary, e);
    mrb_gc_arena_restore(mrb, ai);
  }
  return ary;
}

typedef struct {
  pa_ctx x;
  pm_arena_t *arena;
  pm_parser_t *parser;
} pa_parse_state;

static mrb_value
pa_parse_body(mrb_state *mrb, void *data)
{
  pa_parse_state *st = (pa_parse_state *) data;
  pa_ctx *x = &st->x;
  pm_node_t *root = pm_parse(st->parser);
  mrb_value argv[4];
  argv[0] = pa_node(x, root);
  argv[1] = pa_diagnostics(x, pm_parser_errors_first(st->parser), "ParseError");
  argv[2] = pa_diagnostics(x, pm_parser_warnings_first(st->parser), "ParseWarning");
  argv[3] = x->source;
  return mrb_obj_new(mrb, mrb_class_get_under(mrb, x->prism, "ParseResult"), 4, argv);
}


static mrb_value
pa_s_parse(mrb_state *mrb, mrb_value self)
{
  mrb_value src;
  mrb_get_args(mrb, "S", &src);
  /* A copy, so the tree's slices stay right if the caller changes src. */
  src = mrb_str_dup(mrb, src);
  global_mrb = mrb;

  pa_parse_state st;
  st.x.mrb = mrb;
  st.x.prism = mrb_class_ptr(self);
  st.x.source = src;
  st.arena = pm_arena_new();
  st.parser = pm_parser_new(st.arena, (const uint8_t *) RSTRING_PTR(src), (size_t) RSTRING_LEN(src), NULL);
  st.x.parser = st.parser;
  /* prism's arena is freed whether or not the copy raised (RangeError, or
     NoMemoryError from the mrb_state's allocator). */
  mrb_bool error;
  mrb_value result = mrb_protect_error(mrb, pa_parse_body, &st, &error);
  pm_parser_free(st.parser);
  pm_arena_free(st.arena);
  if (error) mrb_exc_raise(mrb, result);
  return result;
}

void
mrb_picoruby_prism_ast_gem_init(mrb_state *mrb)
{
  struct RClass *prism = mrb_define_module(mrb, "Prism");
  mrb_define_module_function(mrb, prism, "parse", pa_s_parse, MRB_ARGS_REQ(1));
}

void
mrb_picoruby_prism_ast_gem_final(mrb_state *mrb)
{
  (void) mrb;
}

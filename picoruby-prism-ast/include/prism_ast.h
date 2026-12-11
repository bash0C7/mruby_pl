#ifndef PICORUBY_PRISM_AST_H
#define PICORUBY_PRISM_AST_H

/* Shared by src/prism_ast.c and the prism_ast_nodes.c that mrbgem.rake
   generates from prism's config.yml. */
#include <mruby.h>
#include <mruby/variable.h>
#include "prism.h"

typedef struct {
  mrb_state *mrb;
  const pm_parser_t *parser;
  struct RClass *prism;
  mrb_value source;
  int depth;
} pa_ctx;

/* pa_node recurses once per level of the tree. prism caps its own
   recursion, but reads a left-leaning chain (1+1+...+1, a.b.c...) in a loop,
   so the tree can be deeper than that cap; mruby-compiler's codegen refuses
   past the same depth ("too complex expression"). */
#define PA_DEPTH_MAX 256

/* Each value is made and stored under its own arena mark: the parent is
   already protected, so the arena stays one slot per level of nesting. */
#define PA_SET(x, obj, name, expr) do { \
  int pa_ai_ = mrb_gc_arena_save((x)->mrb); \
  mrb_value pa_v_ = (expr); \
  mrb_iv_set((x)->mrb, (obj), mrb_intern_lit((x)->mrb, name), pa_v_); \
  mrb_gc_arena_restore((x)->mrb, pa_ai_); \
} while (0)

/* src/prism_ast.c */
mrb_value pa_node(pa_ctx *x, const pm_node_t *node);
mrb_value pa_node_list(pa_ctx *x, const pm_node_list_t *list);
mrb_value pa_location(pa_ctx *x, const pm_location_t *loc);
mrb_value pa_string(pa_ctx *x, const pm_string_t *s);
mrb_value pa_constant(pa_ctx *x, pm_constant_id_t id);
mrb_value pa_constant_list(pa_ctx *x, const pm_constant_id_list_t *list);
mrb_value pa_integer(pa_ctx *x, const pm_integer_t *i);

/* prism_ast_nodes.c (generated) */
const char *pa_class_name(pm_node_type_t type);
void pa_fields(pa_ctx *x, const pm_node_t *node, mrb_value obj);

#endif

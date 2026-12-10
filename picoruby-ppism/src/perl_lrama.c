/* A Bison parser, made by Lrama 0.8.0.  */

/* Bison implementation for Yacc-like parsers in C

   Copyright (C) 1984, 1989-1990, 2000-2015, 2018-2021 Free Software Foundation,
   Inc.

   This program is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program.  If not, see <https://www.gnu.org/licenses/>.  */

/* As a special exception, you may create a larger work that contains
   part or all of the Bison parser skeleton and distribute that work
   under terms of your choice, so long as that work isn't itself a
   parser generator using the skeleton or a modified version thereof
   as a parser skeleton.  Alternatively, if you modify or redistribute
   the parser skeleton itself, you may (at your option) remove this
   special exception, which will cause the skeleton and the resulting
   Bison output files to be licensed under the GNU General Public
   License without this special exception.

   This special exception was added by the Free Software Foundation in
   version 2.2 of Bison.  */

/* C LALR(1) parser skeleton written by Richard Stallman, by
   simplifying the original so-called "semantic" parser.  */

/* DO NOT RELY ON FEATURES THAT ARE NOT DOCUMENTED in the manual,
   especially those whose name start with YY_ or yy_.  They are
   private implementation details that can be changed or removed.  */

/* All symbols defined below should begin with yy or YY, to avoid
   infringing on user name space.  This should be done even for local
   variables, as they might otherwise be expanded by user macros.
   There are some unavoidable exceptions within include files to
   define necessary library symbols; they are noted "INFRINGES ON
   USER NAME SPACE" below.  */

/* Identify Bison output, and Bison version.  */
#define YYBISON 30802

/* Bison version string.  */
#define YYBISON_VERSION "3.8.2"

/* Skeleton name.  */
#define YYSKELETON_NAME "yacc.c"

/* Pure parsers.  */
#define YYPURE 1

/* Push parsers.  */
#define YYPUSH 0

/* Pull parsers.  */
#define YYPULL 1


/* First part of user prologue.  */
#line 18 "picoruby-ppism/src/perl_lrama.y"

#include <stdarg.h>
#include <string.h>
#include <mruby.h>
#include <mruby/array.h>
#include <mruby/string.h>
#include "ppism_lrama.h"

/* Lrama has no api.prefix; rename by hand so the symbol cannot clash with
 * another yacc parser linked into the same PicoRuby image. */
#define yyparse ppism_lrama_yyparse

#line 82 "picoruby-ppism/src/perl_lrama.c"

# ifndef YY_CAST
#  ifdef __cplusplus
#   define YY_CAST(Type, Val) static_cast<Type> (Val)
#   define YY_REINTERPRET_CAST(Type, Val) reinterpret_cast<Type> (Val)
#  else
#   define YY_CAST(Type, Val) ((Type) (Val))
#   define YY_REINTERPRET_CAST(Type, Val) ((Type) (Val))
#  endif
# endif
# ifndef YY_NULLPTR
#  if defined __cplusplus
#   if 201103L <= __cplusplus
#    define YY_NULLPTR nullptr
#   else
#    define YY_NULLPTR 0
#   endif
#  else
#   define YY_NULLPTR ((void*)0)
#  endif
# endif

/* Use api.header.include to #include this header
   instead of duplicating it here.  */
/* Debug traces.  */
#ifndef YYDEBUG
# define YYDEBUG 0
#endif
#if YYDEBUG && !defined(yydebug)
extern int yydebug;
#endif


/* Token kinds.  */
#ifndef YYTOKENTYPE
# define YYTOKENTYPE
  enum yytokentype
  {
    YYEMPTY = -2,
    YYEOF = 0,                     /* "end of file"  */
    YYerror = 256,                 /* error  */
    YYUNDEF = 257,                 /* "invalid token"  */
    NUM = 258,                     /* NUM  */
    STR = 259,                     /* STR  */
    TERMNODE = 260,                /* TERMNODE  */
    SCALAR = 261,                  /* SCALAR  */
    ARRAY = 262,                   /* ARRAY  */
    HASH = 263,                    /* HASH  */
    ARYLEN = 264,                  /* ARYLEN  */
    QW = 265,                      /* QW  */
    FUNC = 266,                    /* FUNC  */
    WORD0 = 267,                   /* WORD0  */
    UNIOP = 268,                   /* UNIOP  */
    LISTOP = 269,                  /* LISTOP  */
    NAME = 270,                    /* NAME  */
    FATWORD = 271,                 /* FATWORD  */
    CLASSWORD = 272,               /* CLASSWORD  */
    PKGNAME = 273,                 /* PKGNAME  */
    METHNAME = 274,                /* METHNAME  */
    AMPNAME = 275,                 /* AMPNAME  */
    BAREKEY = 276,                 /* BAREKEY  */
    DEREF_NAME = 277,              /* DEREF_NAME  */
    ISACLASS = 278,                /* ISACLASS  */
    SORTNAME = 279,                /* SORTNAME  */
    FHWORD = 280,                  /* FHWORD  */
    FHSCALAR = 281,                /* FHSCALAR  */
    LOOPLABEL = 282,               /* LOOPLABEL  */
    LABEL = 283,                   /* LABEL  */
    PKG_NAME = 284,                /* PKG_NAME  */
    PRINT = 285,                   /* PRINT  */
    PRINT0 = 286,                  /* PRINT0  */
    PRINT_P = 287,                 /* PRINT_P  */
    BLOCKOP = 288,                 /* BLOCKOP  */
    BLOCKOP_P = 289,               /* BLOCKOP_P  */
    ASSIGN = 290,                  /* ASSIGN  */
    OROR = 291,                    /* OROR  */
    ANDAND = 292,                  /* ANDAND  */
    BITOR = 293,                   /* BITOR  */
    BITAND = 294,                  /* BITAND  */
    EQOP = 295,                    /* EQOP  */
    RELOP = 296,                   /* RELOP  */
    ISA = 297,                     /* ISA  */
    SHIFTOP = 298,                 /* SHIFTOP  */
    CONCAT = 299,                  /* CONCAT  */
    MULOP = 300,                   /* MULOP  */
    POW = 301,                     /* POW  */
    INC = 302,                     /* INC  */
    DEC = 303,                     /* DEC  */
    DOTDOT = 304,                  /* DOTDOT  */
    BIND = 305,                    /* BIND  */
    IF = 306,                      /* IF  */
    UNLESS = 307,                  /* UNLESS  */
    WHILE = 308,                   /* WHILE  */
    UNTIL = 309,                   /* UNTIL  */
    FOR = 310,                     /* FOR  */
    ELSIF = 311,                   /* ELSIF  */
    ELSE = 312,                    /* ELSE  */
    SUBDEF = 313,                  /* SUBDEF  */
    ANONSUB = 314,                 /* ANONSUB  */
    RETURN = 315,                  /* RETURN  */
    LAST = 316,                    /* LAST  */
    NEXT = 317,                    /* NEXT  */
    REDO = 318,                    /* REDO  */
    DO = 319,                      /* DO  */
    DO_STMT = 320,                 /* DO_STMT  */
    DOWHILE = 321,                 /* DOWHILE  */
    DOUNTIL = 322,                 /* DOUNTIL  */
    EVAL = 323,                    /* EVAL  */
    TRY = 324,                     /* TRY  */
    CATCH = 325,                   /* CATCH  */
    FINALLY = 326,                 /* FINALLY  */
    PACKAGE = 327,                 /* PACKAGE  */
    YADA = 328,                    /* YADA  */
    USE_PARENT = 329,              /* USE_PARENT  */
    MY = 330,                      /* MY  */
    OUR = 331,                     /* OUR  */
    STATE = 332,                   /* STATE  */
    LOCAL = 333,                   /* LOCAL  */
    OR = 334,                      /* OR  */
    XOR = 335,                     /* XOR  */
    AND = 336,                     /* AND  */
    NOT = 337,                     /* NOT  */
    SIGIL_S = 338,                 /* SIGIL_S  */
    SIGIL_A = 339,                 /* SIGIL_A  */
    SIGIL_H = 340,                 /* SIGIL_H  */
    SIGIL_N = 341,                 /* SIGIL_N  */
    AMP = 342,                     /* AMP  */
    REF = 343,                     /* REF  */
    REFAMP = 344,                  /* REFAMP  */
    ARROW = 345,                   /* ARROW  */
    DEREF_STAR = 346,              /* DEREF_STAR  */
    ANON_LBRACE = 347,             /* ANON_LBRACE  */
    SUB_LBRACE = 348,              /* SUB_LBRACE  */
    SLICE_LBRACE = 349,            /* SLICE_LBRACE  */
    DEREF_LBRACE = 350,            /* DEREF_LBRACE  */
    FH_LBRACE = 351,               /* FH_LBRACE  */
    DECL_LPAREN = 352,             /* DECL_LPAREN  */
    SIG_LPAREN = 353,              /* SIG_LPAREN  */
    RPAREN_X = 354,                /* RPAREN_X  */
    SIGVAR = 355,                  /* SIGVAR  */
    SIGDEF = 356,                  /* SIGDEF  */
    BADTOK = 357,                  /* BADTOK  */
    LOWEST = 358,                  /* LOWEST  */
    UMINUS = 359,                  /* UMINUS  */
    NOSUFFIX = 360                 /* NOSUFFIX  */
  };
  typedef enum yytokentype yytoken_kind_t;
#endif

/* Value type.  */

#if ! defined YYSTYPE && ! defined YYSTYPE_IS_DECLARED
union YYSTYPE
{
#line 31 "picoruby-ppism/src/perl_lrama.y"

  mrb_value node;

#line 241 "picoruby-ppism/src/perl_lrama.c"

};
typedef union YYSTYPE YYSTYPE;
# define YYSTYPE_IS_TRIVIAL 1
# define YYSTYPE_IS_DECLARED 1
#endif


/* Location type.  */
#if ! defined YYLTYPE && ! defined YYLTYPE_IS_DECLARED
typedef struct YYLTYPE YYLTYPE;
struct YYLTYPE
{
  int first_line;
  int first_column;
  int last_line;
  int last_column;
};
# define YYLTYPE_IS_DECLARED 1
# define YYLTYPE_IS_TRIVIAL 1
#endif




int yyparse (ppism_lrama_state *p);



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


/* Symbol kind.  */
enum yysymbol_kind_t
{
  YYSYMBOL_YYEMPTY = -2,
  YYSYMBOL_YYEOF = 0,                      /* "end of file"  */
  YYSYMBOL_YYerror = 1,                    /* error  */
  YYSYMBOL_YYUNDEF = 2,                    /* "invalid token"  */
  YYSYMBOL_NUM = 3,                        /* NUM  */
  YYSYMBOL_STR = 4,                        /* STR  */
  YYSYMBOL_TERMNODE = 5,                   /* TERMNODE  */
  YYSYMBOL_SCALAR = 6,                     /* SCALAR  */
  YYSYMBOL_ARRAY = 7,                      /* ARRAY  */
  YYSYMBOL_HASH = 8,                       /* HASH  */
  YYSYMBOL_ARYLEN = 9,                     /* ARYLEN  */
  YYSYMBOL_QW = 10,                        /* QW  */
  YYSYMBOL_FUNC = 11,                      /* FUNC  */
  YYSYMBOL_WORD0 = 12,                     /* WORD0  */
  YYSYMBOL_UNIOP = 13,                     /* UNIOP  */
  YYSYMBOL_LISTOP = 14,                    /* LISTOP  */
  YYSYMBOL_NAME = 15,                      /* NAME  */
  YYSYMBOL_FATWORD = 16,                   /* FATWORD  */
  YYSYMBOL_CLASSWORD = 17,                 /* CLASSWORD  */
  YYSYMBOL_PKGNAME = 18,                   /* PKGNAME  */
  YYSYMBOL_METHNAME = 19,                  /* METHNAME  */
  YYSYMBOL_AMPNAME = 20,                   /* AMPNAME  */
  YYSYMBOL_BAREKEY = 21,                   /* BAREKEY  */
  YYSYMBOL_DEREF_NAME = 22,                /* DEREF_NAME  */
  YYSYMBOL_ISACLASS = 23,                  /* ISACLASS  */
  YYSYMBOL_SORTNAME = 24,                  /* SORTNAME  */
  YYSYMBOL_FHWORD = 25,                    /* FHWORD  */
  YYSYMBOL_FHSCALAR = 26,                  /* FHSCALAR  */
  YYSYMBOL_LOOPLABEL = 27,                 /* LOOPLABEL  */
  YYSYMBOL_LABEL = 28,                     /* LABEL  */
  YYSYMBOL_PKG_NAME = 29,                  /* PKG_NAME  */
  YYSYMBOL_PRINT = 30,                     /* PRINT  */
  YYSYMBOL_PRINT0 = 31,                    /* PRINT0  */
  YYSYMBOL_PRINT_P = 32,                   /* PRINT_P  */
  YYSYMBOL_BLOCKOP = 33,                   /* BLOCKOP  */
  YYSYMBOL_BLOCKOP_P = 34,                 /* BLOCKOP_P  */
  YYSYMBOL_ASSIGN = 35,                    /* ASSIGN  */
  YYSYMBOL_OROR = 36,                      /* OROR  */
  YYSYMBOL_ANDAND = 37,                    /* ANDAND  */
  YYSYMBOL_BITOR = 38,                     /* BITOR  */
  YYSYMBOL_BITAND = 39,                    /* BITAND  */
  YYSYMBOL_EQOP = 40,                      /* EQOP  */
  YYSYMBOL_RELOP = 41,                     /* RELOP  */
  YYSYMBOL_ISA = 42,                       /* ISA  */
  YYSYMBOL_SHIFTOP = 43,                   /* SHIFTOP  */
  YYSYMBOL_CONCAT = 44,                    /* CONCAT  */
  YYSYMBOL_MULOP = 45,                     /* MULOP  */
  YYSYMBOL_POW = 46,                       /* POW  */
  YYSYMBOL_INC = 47,                       /* INC  */
  YYSYMBOL_DEC = 48,                       /* DEC  */
  YYSYMBOL_DOTDOT = 49,                    /* DOTDOT  */
  YYSYMBOL_BIND = 50,                      /* BIND  */
  YYSYMBOL_IF = 51,                        /* IF  */
  YYSYMBOL_UNLESS = 52,                    /* UNLESS  */
  YYSYMBOL_WHILE = 53,                     /* WHILE  */
  YYSYMBOL_UNTIL = 54,                     /* UNTIL  */
  YYSYMBOL_FOR = 55,                       /* FOR  */
  YYSYMBOL_ELSIF = 56,                     /* ELSIF  */
  YYSYMBOL_ELSE = 57,                      /* ELSE  */
  YYSYMBOL_SUBDEF = 58,                    /* SUBDEF  */
  YYSYMBOL_ANONSUB = 59,                   /* ANONSUB  */
  YYSYMBOL_RETURN = 60,                    /* RETURN  */
  YYSYMBOL_LAST = 61,                      /* LAST  */
  YYSYMBOL_NEXT = 62,                      /* NEXT  */
  YYSYMBOL_REDO = 63,                      /* REDO  */
  YYSYMBOL_DO = 64,                        /* DO  */
  YYSYMBOL_DO_STMT = 65,                   /* DO_STMT  */
  YYSYMBOL_DOWHILE = 66,                   /* DOWHILE  */
  YYSYMBOL_DOUNTIL = 67,                   /* DOUNTIL  */
  YYSYMBOL_EVAL = 68,                      /* EVAL  */
  YYSYMBOL_TRY = 69,                       /* TRY  */
  YYSYMBOL_CATCH = 70,                     /* CATCH  */
  YYSYMBOL_FINALLY = 71,                   /* FINALLY  */
  YYSYMBOL_PACKAGE = 72,                   /* PACKAGE  */
  YYSYMBOL_YADA = 73,                      /* YADA  */
  YYSYMBOL_USE_PARENT = 74,                /* USE_PARENT  */
  YYSYMBOL_MY = 75,                        /* MY  */
  YYSYMBOL_OUR = 76,                       /* OUR  */
  YYSYMBOL_STATE = 77,                     /* STATE  */
  YYSYMBOL_LOCAL = 78,                     /* LOCAL  */
  YYSYMBOL_OR = 79,                        /* OR  */
  YYSYMBOL_XOR = 80,                       /* XOR  */
  YYSYMBOL_AND = 81,                       /* AND  */
  YYSYMBOL_NOT = 82,                       /* NOT  */
  YYSYMBOL_SIGIL_S = 83,                   /* SIGIL_S  */
  YYSYMBOL_SIGIL_A = 84,                   /* SIGIL_A  */
  YYSYMBOL_SIGIL_H = 85,                   /* SIGIL_H  */
  YYSYMBOL_SIGIL_N = 86,                   /* SIGIL_N  */
  YYSYMBOL_AMP = 87,                       /* AMP  */
  YYSYMBOL_REF = 88,                       /* REF  */
  YYSYMBOL_REFAMP = 89,                    /* REFAMP  */
  YYSYMBOL_ARROW = 90,                     /* ARROW  */
  YYSYMBOL_DEREF_STAR = 91,                /* DEREF_STAR  */
  YYSYMBOL_ANON_LBRACE = 92,               /* ANON_LBRACE  */
  YYSYMBOL_SUB_LBRACE = 93,                /* SUB_LBRACE  */
  YYSYMBOL_SLICE_LBRACE = 94,              /* SLICE_LBRACE  */
  YYSYMBOL_DEREF_LBRACE = 95,              /* DEREF_LBRACE  */
  YYSYMBOL_FH_LBRACE = 96,                 /* FH_LBRACE  */
  YYSYMBOL_DECL_LPAREN = 97,               /* DECL_LPAREN  */
  YYSYMBOL_SIG_LPAREN = 98,                /* SIG_LPAREN  */
  YYSYMBOL_RPAREN_X = 99,                  /* RPAREN_X  */
  YYSYMBOL_SIGVAR = 100,                   /* SIGVAR  */
  YYSYMBOL_SIGDEF = 101,                   /* SIGDEF  */
  YYSYMBOL_102_ = 102,                     /* '+'  */
  YYSYMBOL_103_ = 103,                     /* '-'  */
  YYSYMBOL_104_ = 104,                     /* '!'  */
  YYSYMBOL_105_ = 105,                     /* '~'  */
  YYSYMBOL_BADTOK = 106,                   /* BADTOK  */
  YYSYMBOL_LOWEST = 107,                   /* LOWEST  */
  YYSYMBOL_108_ = 108,                     /* ','  */
  YYSYMBOL_109_ = 109,                     /* ':'  */
  YYSYMBOL_110_ = 110,                     /* '?'  */
  YYSYMBOL_UMINUS = 111,                   /* UMINUS  */
  YYSYMBOL_NOSUFFIX = 112,                 /* NOSUFFIX  */
  YYSYMBOL_113_ = 113,                     /* '('  */
  YYSYMBOL_114_ = 114,                     /* '['  */
  YYSYMBOL_115_ = 115,                     /* ';'  */
  YYSYMBOL_116_ = 116,                     /* '{'  */
  YYSYMBOL_117_ = 117,                     /* '}'  */
  YYSYMBOL_118_ = 118,                     /* ')'  */
  YYSYMBOL_119_ = 119,                     /* ']'  */
  YYSYMBOL_YYACCEPT = 120,                 /* $accept  */
  YYSYMBOL_program = 121,                  /* program  */
  YYSYMBOL_body = 122,                     /* body  */
  YYSYMBOL_stmts = 123,                    /* stmts  */
  YYSYMBOL_block = 124,                    /* block  */
  YYSYMBOL_lsimple = 125,                  /* lsimple  */
  YYSYMBOL_nomod = 126,                    /* nomod  */
  YYSYMBOL_simple = 127,                   /* simple  */
  YYSYMBOL_base = 128,                     /* base  */
  YYSYMBOL_compound = 129,                 /* compound  */
  YYSYMBOL_decl_kw = 130,                  /* decl_kw  */
  YYSYMBOL_cond = 131,                     /* cond  */
  YYSYMBOL_elsifs = 132,                   /* elsifs  */
  YYSYMBOL_else_opt = 133,                 /* else_opt  */
  YYSYMBOL_foreach_list = 134,             /* foreach_list  */
  YYSYMBOL_opt_expr = 135,                 /* opt_expr  */
  YYSYMBOL_sig_opt = 136,                  /* sig_opt  */
  YYSYMBOL_sigparams = 137,                /* sigparams  */
  YYSYMBOL_lowexpr = 138,                  /* lowexpr  */
  YYSYMBOL_comma = 139,                    /* comma  */
  YYSYMBOL_items = 140,                    /* items  */
  YYSYMBOL_expr = 141,                     /* expr  */
  YYSYMBOL_term = 142,                     /* term  */
  YYSYMBOL_post = 143,                     /* post  */
  YYSYMBOL_subs = 144,                     /* subs  */
  YYSYMBOL_hsub = 145,                     /* hsub  */
  YYSYMBOL_primary = 146,                  /* primary  */
  YYSYMBOL_deref_target = 147,             /* deref_target  */
  YYSYMBOL_fh = 148,                       /* fh  */
  YYSYMBOL_bfn = 149,                      /* bfn  */
  YYSYMBOL_myvar = 150,                    /* myvar  */
  YYSYMBOL_myvars = 151,                   /* myvars  */
  YYSYMBOL_localvars = 152                 /* localvars  */
};
typedef enum yysymbol_kind_t yysymbol_kind_t;




#ifdef short
# undef short
#endif

/* On compilers that do not define __PTRDIFF_MAX__ etc., make sure
   <limits.h> and (if available) <stdint.h> are included
   so that the code can choose integer types of a good width.  */

#ifndef __PTRDIFF_MAX__
# include <limits.h> /* INFRINGES ON USER NAME SPACE */
# if defined __STDC_VERSION__ && 199901 <= __STDC_VERSION__
#  include <stdint.h> /* INFRINGES ON USER NAME SPACE */
#  define YY_STDINT_H
# endif
#endif

/* Narrow types that promote to a signed type and that can represent a
   signed or unsigned integer of at least N bits.  In tables they can
   save space and decrease cache pressure.  Promoting to a signed type
   helps avoid bugs in integer arithmetic.  */

#ifdef __INT_LEAST8_MAX__
typedef __INT_LEAST8_TYPE__ yytype_int8;
#elif defined YY_STDINT_H
typedef int_least8_t yytype_int8;
#else
typedef signed char yytype_int8;
#endif

#ifdef __INT_LEAST16_MAX__
typedef __INT_LEAST16_TYPE__ yytype_int16;
#elif defined YY_STDINT_H
typedef int_least16_t yytype_int16;
#else
typedef short yytype_int16;
#endif

/* Work around bug in HP-UX 11.23, which defines these macros
   incorrectly for preprocessor constants.  This workaround can likely
   be removed in 2023, as HPE has promised support for HP-UX 11.23
   (aka HP-UX 11i v2) only through the end of 2022; see Table 2 of
   <https://h20195.www2.hpe.com/V2/getpdf.aspx/4AA4-7673ENW.pdf>.  */
#ifdef __hpux
# undef UINT_LEAST8_MAX
# undef UINT_LEAST16_MAX
# define UINT_LEAST8_MAX 255
# define UINT_LEAST16_MAX 65535
#endif

#if defined __UINT_LEAST8_MAX__ && __UINT_LEAST8_MAX__ <= __INT_MAX__
typedef __UINT_LEAST8_TYPE__ yytype_uint8;
#elif (!defined __UINT_LEAST8_MAX__ && defined YY_STDINT_H \
       && UINT_LEAST8_MAX <= INT_MAX)
typedef uint_least8_t yytype_uint8;
#elif !defined __UINT_LEAST8_MAX__ && UCHAR_MAX <= INT_MAX
typedef unsigned char yytype_uint8;
#else
typedef short yytype_uint8;
#endif

#if defined __UINT_LEAST16_MAX__ && __UINT_LEAST16_MAX__ <= __INT_MAX__
typedef __UINT_LEAST16_TYPE__ yytype_uint16;
#elif (!defined __UINT_LEAST16_MAX__ && defined YY_STDINT_H \
       && UINT_LEAST16_MAX <= INT_MAX)
typedef uint_least16_t yytype_uint16;
#elif !defined __UINT_LEAST16_MAX__ && USHRT_MAX <= INT_MAX
typedef unsigned short yytype_uint16;
#else
typedef int yytype_uint16;
#endif

#ifndef YYPTRDIFF_T
# if defined __PTRDIFF_TYPE__ && defined __PTRDIFF_MAX__
#  define YYPTRDIFF_T __PTRDIFF_TYPE__
#  define YYPTRDIFF_MAXIMUM __PTRDIFF_MAX__
# elif defined PTRDIFF_MAX
#  ifndef ptrdiff_t
#   include <stddef.h> /* INFRINGES ON USER NAME SPACE */
#  endif
#  define YYPTRDIFF_T ptrdiff_t
#  define YYPTRDIFF_MAXIMUM PTRDIFF_MAX
# else
#  define YYPTRDIFF_T long
#  define YYPTRDIFF_MAXIMUM LONG_MAX
# endif
#endif

#ifndef YYSIZE_T
# ifdef __SIZE_TYPE__
#  define YYSIZE_T __SIZE_TYPE__
# elif defined size_t
#  define YYSIZE_T size_t
# elif defined __STDC_VERSION__ && 199901 <= __STDC_VERSION__
#  include <stddef.h> /* INFRINGES ON USER NAME SPACE */
#  define YYSIZE_T size_t
# else
#  define YYSIZE_T unsigned
# endif
#endif

#define YYSIZE_MAXIMUM                                  \
  YY_CAST (YYPTRDIFF_T,                                 \
           (YYPTRDIFF_MAXIMUM < YY_CAST (YYSIZE_T, -1)  \
            ? YYPTRDIFF_MAXIMUM                         \
            : YY_CAST (YYSIZE_T, -1)))

#define YYSIZEOF(X) YY_CAST (YYPTRDIFF_T, sizeof (X))


/* Stored state numbers (used for stacks). */
typedef yytype_int16 yy_state_t;

/* State numbers in computations.  */
typedef int yy_state_fast_t;

#ifndef YY_
# if defined YYENABLE_NLS && YYENABLE_NLS
#  if ENABLE_NLS
#   include <libintl.h> /* INFRINGES ON USER NAME SPACE */
#   define YY_(Msgid) dgettext ("bison-runtime", Msgid)
#  endif
# endif
# ifndef YY_
#  define YY_(Msgid) Msgid
# endif
#endif


#ifndef YY_ATTRIBUTE_PURE
# if defined __GNUC__ && 2 < __GNUC__ + (96 <= __GNUC_MINOR__)
#  define YY_ATTRIBUTE_PURE __attribute__ ((__pure__))
# else
#  define YY_ATTRIBUTE_PURE
# endif
#endif

#ifndef YY_ATTRIBUTE_UNUSED
# if defined __GNUC__ && 2 < __GNUC__ + (7 <= __GNUC_MINOR__)
#  define YY_ATTRIBUTE_UNUSED __attribute__ ((__unused__))
# else
#  define YY_ATTRIBUTE_UNUSED
# endif
#endif

/* Suppress unused-variable warnings by "using" E.  */
#if ! defined lint || defined __GNUC__
# define YY_USE(E) ((void) (E))
#else
# define YY_USE(E) /* empty */
#endif

/* Suppress an incorrect diagnostic about yylval being uninitialized.  */
#if defined __GNUC__ && ! defined __ICC && 406 <= __GNUC__ * 100 + __GNUC_MINOR__
# if __GNUC__ * 100 + __GNUC_MINOR__ < 407
#  define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN                           \
    _Pragma ("GCC diagnostic push")                                     \
    _Pragma ("GCC diagnostic ignored \"-Wuninitialized\"")
# else
#  define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN                           \
    _Pragma ("GCC diagnostic push")                                     \
    _Pragma ("GCC diagnostic ignored \"-Wuninitialized\"")              \
    _Pragma ("GCC diagnostic ignored \"-Wmaybe-uninitialized\"")
# endif
# define YY_IGNORE_MAYBE_UNINITIALIZED_END      \
    _Pragma ("GCC diagnostic pop")
#else
# define YY_INITIAL_VALUE(Value) Value
#endif
#ifndef YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
# define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
# define YY_IGNORE_MAYBE_UNINITIALIZED_END
#endif
#ifndef YY_INITIAL_VALUE
# define YY_INITIAL_VALUE(Value) /* Nothing. */
#endif

#if defined __cplusplus && defined __GNUC__ && ! defined __ICC && 6 <= __GNUC__
# define YY_IGNORE_USELESS_CAST_BEGIN                          \
    _Pragma ("GCC diagnostic push")                            \
    _Pragma ("GCC diagnostic ignored \"-Wuseless-cast\"")
# define YY_IGNORE_USELESS_CAST_END            \
    _Pragma ("GCC diagnostic pop")
#endif
#ifndef YY_IGNORE_USELESS_CAST_BEGIN
# define YY_IGNORE_USELESS_CAST_BEGIN
# define YY_IGNORE_USELESS_CAST_END
#endif


#define YY_ASSERT(E) ((void) (0 && (E)))

#if 1

/* The parser invokes alloca or malloc; define the necessary symbols.  */

# ifdef YYSTACK_USE_ALLOCA
#  if YYSTACK_USE_ALLOCA
#   ifdef __GNUC__
#    define YYSTACK_ALLOC __builtin_alloca
#   elif defined __BUILTIN_VA_ARG_INCR
#    include <alloca.h> /* INFRINGES ON USER NAME SPACE */
#   elif defined _AIX
#    define YYSTACK_ALLOC __alloca
#   elif defined _MSC_VER
#    include <malloc.h> /* INFRINGES ON USER NAME SPACE */
#    define alloca _alloca
#   else
#    define YYSTACK_ALLOC alloca
#    if ! defined _ALLOCA_H && ! defined EXIT_SUCCESS
#     include <stdlib.h> /* INFRINGES ON USER NAME SPACE */
      /* Use EXIT_SUCCESS as a witness for stdlib.h.  */
#     ifndef EXIT_SUCCESS
#      define EXIT_SUCCESS 0
#     endif
#    endif
#   endif
#  endif
# endif

# ifdef YYSTACK_ALLOC
   /* Pacify GCC's 'empty if-body' warning.  */
#  define YYSTACK_FREE(Ptr) do { /* empty */; } while (0)
#  ifndef YYSTACK_ALLOC_MAXIMUM
    /* The OS might guarantee only one guard page at the bottom of the stack,
       and a page size can be as small as 4096 bytes.  So we cannot safely
       invoke alloca (N) if N exceeds 4096.  Use a slightly smaller number
       to allow for a few compiler-allocated temporary stack slots.  */
#   define YYSTACK_ALLOC_MAXIMUM 4032 /* reasonable circa 2006 */
#  endif
# else
#  define YYSTACK_ALLOC YYMALLOC
#  define YYSTACK_FREE YYFREE
#  ifndef YYSTACK_ALLOC_MAXIMUM
#   define YYSTACK_ALLOC_MAXIMUM YYSIZE_MAXIMUM
#  endif
#  if (defined __cplusplus && ! defined EXIT_SUCCESS \
       && ! ((defined YYMALLOC || defined malloc) \
             && (defined YYFREE || defined free)))
#   include <stdlib.h> /* INFRINGES ON USER NAME SPACE */
#   ifndef EXIT_SUCCESS
#    define EXIT_SUCCESS 0
#   endif
#  endif
#  ifndef YYMALLOC
#   define YYMALLOC malloc
#   if ! defined malloc && ! defined EXIT_SUCCESS
void *malloc (YYSIZE_T); /* INFRINGES ON USER NAME SPACE */
#   endif
#  endif
#  ifndef YYFREE
#   define YYFREE free
#   if ! defined free && ! defined EXIT_SUCCESS
void free (void *); /* INFRINGES ON USER NAME SPACE */
#   endif
#  endif
# endif
#endif /* 1 */

#if (! defined yyoverflow \
     && (! defined __cplusplus \
         || (defined YYLTYPE_IS_TRIVIAL && YYLTYPE_IS_TRIVIAL \
             && defined YYSTYPE_IS_TRIVIAL && YYSTYPE_IS_TRIVIAL)))

/* A type that is properly aligned for any stack member.  */
union yyalloc
{
  yy_state_t yyss_alloc;
  YYSTYPE yyvs_alloc;
  YYLTYPE yyls_alloc;
};

/* The size of the maximum gap between one aligned stack and the next.  */
# define YYSTACK_GAP_MAXIMUM (YYSIZEOF (union yyalloc) - 1)

/* The size of an array large to enough to hold all stacks, each with
   N elements.  */
# define YYSTACK_BYTES(N) \
     ((N) * (YYSIZEOF (yy_state_t) + YYSIZEOF (YYSTYPE) \
             + YYSIZEOF (YYLTYPE)) \
      + 2 * YYSTACK_GAP_MAXIMUM)

# define YYCOPY_NEEDED 1

/* Relocate STACK from its old location to the new one.  The
   local variables YYSIZE and YYSTACKSIZE give the old and new number of
   elements in the stack, and YYPTR gives the new location of the
   stack.  Advance YYPTR to a properly aligned location for the next
   stack.  */
# define YYSTACK_RELOCATE(Stack_alloc, Stack)                           \
    do                                                                  \
      {                                                                 \
        YYPTRDIFF_T yynewbytes;                                         \
        YYCOPY (&yyptr->Stack_alloc, Stack, yysize);                    \
        Stack = &yyptr->Stack_alloc;                                    \
        yynewbytes = yystacksize * YYSIZEOF (*Stack) + YYSTACK_GAP_MAXIMUM; \
        yyptr += yynewbytes / YYSIZEOF (*yyptr);                        \
      }                                                                 \
    while (0)

#endif

#if defined YYCOPY_NEEDED && YYCOPY_NEEDED
/* Copy COUNT objects from SRC to DST.  The source and destination do
   not overlap.  */
# ifndef YYCOPY
#  if defined __GNUC__ && 1 < __GNUC__
#   define YYCOPY(Dst, Src, Count) \
      __builtin_memcpy (Dst, Src, YY_CAST (YYSIZE_T, (Count)) * sizeof (*(Src)))
#  else
#   define YYCOPY(Dst, Src, Count)              \
      do                                        \
        {                                       \
          YYPTRDIFF_T yyi;                      \
          for (yyi = 0; yyi < (Count); yyi++)   \
            (Dst)[yyi] = (Src)[yyi];            \
        }                                       \
      while (0)
#  endif
# endif
#endif /* !YYCOPY_NEEDED */

/* YYFINAL -- State number of the termination state.  */
#define YYFINAL  4
/* YYLAST -- Last index in YYTABLE.  */
#define YYLAST   3963

/* YYNTOKENS -- Number of terminals.  */
#define YYNTOKENS  120
/* YYNNTS -- Number of nonterminals.  */
#define YYNNTS  33
/* YYNRULES -- Number of rules.  */
#define YYNRULES  217
/* YYNSTATES -- Number of states.  */
#define YYNSTATES  392

/* YYMAXUTOK -- Last valid token kind.  */
#define YYMAXUTOK   360


/* YYTRANSLATE(TOKEN-NUM) -- Symbol number corresponding to TOKEN-NUM
   as returned by yylex, with out-of-bounds checking.  */
#define YYTRANSLATE(YYX)                                \
  (0 <= (YYX) && (YYX) <= YYMAXUTOK                     \
   ? YY_CAST (yysymbol_kind_t, yytranslate[YYX])        \
   : YYSYMBOL_YYUNDEF)

/* YYTRANSLATE[TOKEN-NUM] -- Symbol number corresponding to TOKEN-NUM
   as returned by yylex.  */
static const yytype_int8 yytranslate[] =
{
       0,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,   104,     2,     2,     2,     2,     2,     2,
     113,   118,     2,   102,   108,   103,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,   109,   115,
       2,     2,     2,   110,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,   114,     2,   119,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,   116,     2,   117,   105,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     1,     2,     3,     4,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,    17,    18,    19,    20,    21,    22,    23,    24,
      25,    26,    27,    28,    29,    30,    31,    32,    33,    34,
      35,    36,    37,    38,    39,    40,    41,    42,    43,    44,
      45,    46,    47,    48,    49,    50,    51,    52,    53,    54,
      55,    56,    57,    58,    59,    60,    61,    62,    63,    64,
      65,    66,    67,    68,    69,    70,    71,    72,    73,    74,
      75,    76,    77,    78,    79,    80,    81,    82,    83,    84,
      85,    86,    87,    88,    89,    90,    91,    92,    93,    94,
      95,    96,    97,    98,    99,   100,   101,   106,   107,   111,
     112
};

#if YYDEBUG
/* YYRLINE[YYN] -- Source line where rule number YYN was defined.  */
static const yytype_int16 yyrline[] =
{
       0,   147,   147,   152,   153,   157,   158,   159,   160,   161,
     165,   170,   171,   172,   177,   178,   179,   180,   187,   188,
     189,   190,   191,   192,   196,   197,   198,   199,   200,   201,
     202,   203,   204,   206,   210,   216,   223,   224,   228,   232,
     237,   242,   247,   251,   256,   260,   262,   263,   267,   268,
     272,   276,   281,   282,   283,   287,   291,   292,   296,   297,
     301,   302,   306,   307,   313,   314,   318,   319,   320,   326,
     327,   328,   329,   330,   336,   337,   338,   339,   343,   344,
     348,   349,   350,   351,   352,   353,   354,   355,   359,   360,
     361,   362,   363,   364,   365,   366,   367,   368,   369,   370,
     371,   372,   376,   377,   378,   383,   384,   385,   386,   387,
     388,   389,   390,   391,   392,   393,   394,   398,   407,   408,
     409,   410,   411,   412,   413,   418,   419,   420,   421,   422,
     426,   427,   428,   437,   438,   439,   440,   441,   442,   443,
     444,   449,   450,   456,   460,   461,   462,   463,   464,   465,
     466,   467,   468,   472,   476,   477,   478,   479,   480,   485,
     490,   491,   492,   493,   494,   495,   496,   497,   498,   499,
     500,   502,   503,   504,   505,   506,   507,   508,   509,   510,
     511,   512,   513,   514,   515,   516,   517,   521,   525,   526,
     527,   528,   532,   533,   534,   535,   539,   540,   541,   542,
     546,   550,   558,   559,   566,   572,   573,   574,   578,   582,
     583,   584,   589,   590,   591,   595,   596,   597
};
#endif

/** Accessing symbol of state STATE.  */
#define YY_ACCESSING_SYMBOL(State) YY_CAST (yysymbol_kind_t, yystos[State])

#if 1
/* The user-facing name of the symbol whose (internal) number is
   YYSYMBOL.  No bounds checking.  */
static const char *yysymbol_name (yysymbol_kind_t yysymbol) YY_ATTRIBUTE_UNUSED;

/* YYTNAME[SYMBOL-NUM] -- String name of the symbol SYMBOL-NUM.
   First, the terminals, then, starting at YYNTOKENS, nonterminals.  */
static const char *const yytname[] =
{
  "\"end of file\"", "error", "\"invalid token\"", "NUM", "STR",
  "TERMNODE", "SCALAR", "ARRAY", "HASH", "ARYLEN", "QW", "FUNC", "WORD0",
  "UNIOP", "LISTOP", "NAME", "FATWORD", "CLASSWORD", "PKGNAME", "METHNAME",
  "AMPNAME", "BAREKEY", "DEREF_NAME", "ISACLASS", "SORTNAME", "FHWORD",
  "FHSCALAR", "LOOPLABEL", "LABEL", "PKG_NAME", "PRINT", "PRINT0",
  "PRINT_P", "BLOCKOP", "BLOCKOP_P", "ASSIGN", "OROR", "ANDAND", "BITOR",
  "BITAND", "EQOP", "RELOP", "ISA", "SHIFTOP", "CONCAT", "MULOP", "POW",
  "INC", "DEC", "DOTDOT", "BIND", "IF", "UNLESS", "WHILE", "UNTIL", "FOR",
  "ELSIF", "ELSE", "SUBDEF", "ANONSUB", "RETURN", "LAST", "NEXT", "REDO",
  "DO", "DO_STMT", "DOWHILE", "DOUNTIL", "EVAL", "TRY", "CATCH", "FINALLY",
  "PACKAGE", "YADA", "USE_PARENT", "MY", "OUR", "STATE", "LOCAL", "OR",
  "XOR", "AND", "NOT", "SIGIL_S", "SIGIL_A", "SIGIL_H", "SIGIL_N", "AMP",
  "REF", "REFAMP", "ARROW", "DEREF_STAR", "ANON_LBRACE", "SUB_LBRACE",
  "SLICE_LBRACE", "DEREF_LBRACE", "FH_LBRACE", "DECL_LPAREN", "SIG_LPAREN",
  "RPAREN_X", "SIGVAR", "SIGDEF", "'+'", "'-'", "'!'", "'~'", "BADTOK",
  "LOWEST", "','", "':'", "'?'", "UMINUS", "NOSUFFIX", "'('", "'['", "';'",
  "'{'", "'}'", "')'", "']'", "$accept", "program", "body", "stmts",
  "block", "lsimple", "nomod", "simple", "base", "compound", "decl_kw",
  "cond", "elsifs", "else_opt", "foreach_list", "opt_expr", "sig_opt",
  "sigparams", "lowexpr", "comma", "items", "expr", "term", "post", "subs",
  "hsub", "primary", "deref_target", "fh", "bfn", "myvar", "myvars",
  "localvars", YY_NULLPTR
};

static const char *
yysymbol_name (yysymbol_kind_t yysymbol)
{
  return yytname[yysymbol];
}
#endif

#define YYPACT_NINF (-309)

#define yypact_value_is_default(Yyn) \
  ((Yyn) == YYPACT_NINF)

#define YYTABLE_NINF (-1)

#define yytable_value_is_error(Yyn) \
  ((Yyn) == YYTABLE_NINF)

/* YYPACT[STATE-NUM] -- Index in YYTABLE of the portion describing
   STATE-NUM.  */
static const yytype_int16 yypact[] =
{
    -309,    30,  -309,  2409,  -309,  -309,  -309,  -309,   -66,   -81,
    -309,  -309,  -309,   -99,  -309,  3647,  3647,  -309,  -309,  -309,
     -64,  2751,  -309,   -61,  2637,   -34,  3759,  3759,   -30,   -30,
      -2,     0,    32,    61,    21,  3087,   104,   124,   165,    13,
      13,    13,    13,   164,  -309,  -309,    33,    36,    49,  3849,
    3087,    20,    20,    20,    20,    52,  3199,  2294,  3647,  3647,
    3647,  3647,   696,   347,  -309,  -309,  -309,    19,  -309,   219,
    -309,  -309,    46,  -309,    94,   289,   157,    26,   -47,  -309,
    2863,  3087,  -309,  3087,  3087,   928,   105,  -309,  2523,  -309,
    -309,  3087,  -309,  3647,   464,  3647,  -309,  -309,  3311,   580,
    -309,  -309,  3087,    13,    13,  1044,    13,  1160,    13,    91,
    -309,  -309,  -309,  3087,    55,    -1,  -309,    13,    46,  -309,
    -309,  -309,  -309,    39,  -309,   140,    13,  -309,  -309,  -309,
    -309,  -309,  -309,  -309,  -309,  -309,  -309,   121,  -309,  -309,
    2975,   -24,  -309,  -309,  -309,   100,   109,   195,  -309,  -309,
      77,  -309,  -309,  -309,  -309,  -309,   103,   218,  -309,   -15,
     101,  -309,  3087,  3087,  3087,  3087,  3087,  3087,  3087,  3087,
    3647,  3647,  3647,  3647,  3647,  3647,  3647,  3647,  3423,  3647,
    3647,  3647,  3647,  3647,  3647,  3647,  3647,  3647,  3647,  -309,
    -309,     9,  3087,  -309,   106,  3535,   428,   102,   478,   107,
    -309,    88,  -309,  -309,   544,  -309,  -309,   412,  1276,  -309,
    3647,  -309,  1392,  -309,   420,   812,   454,  -309,  -309,    13,
    -309,    13,  -309,  1508,    13,   112,   482,  -309,    91,  -309,
      13,   -25,  -309,  3087,  3087,   111,  -309,     2,    10,    14,
    2204,   122,   637,  3087,  -309,  1624,  1740,  -309,  -309,  3087,
    -309,   114,  -309,  -309,    46,    46,    46,    46,    46,   148,
     148,  -309,  2211,  2211,   246,   264,   403,   360,   191,   105,
    -309,   105,   146,    42,   229,   477,  -309,    42,    42,  2211,
     135,  -309,   134,  -309,  1856,  3087,  -309,   197,  -309,   152,
    -309,  -309,  -309,  -309,  -309,  -309,  -309,  -309,   522,  -309,
    -309,   527,  -309,  1972,  -309,   536,  -309,    87,    87,  -309,
    -309,  -309,   541,  -309,  3087,    13,    17,    13,  -309,   179,
    -309,    46,    46,   286,  -309,   187,  -309,  -309,  -309,   -37,
    -309,  -309,   263,  -309,   551,  -309,   555,   307,  3087,  3647,
    2088,  -309,   562,   337,  -309,  -309,  -309,  -309,  -309,   570,
    -309,   -30,    13,  -309,  -309,  -309,   186,    46,  -309,    91,
    -309,  3647,   200,  -309,  -309,  -309,  -309,  -309,  -309,   405,
    2211,  -309,   597,  -309,  -309,  -309,    13,  -309,  3087,    13,
    2211,    13,  -309,  -309,  -309,   201,  -309,   242,    13,    13,
    -309,  -309
};

/* YYDEFACT[STATE-NUM] -- Default reduction number in state STATE-NUM.
   Performed when YYTABLE does not specify something else to do.  Zero
   means the default is an error.  */
static const yytype_uint8 yydefact[] =
{
       5,     0,     2,     3,     1,   144,   145,   146,   147,   148,
     149,   150,   151,     0,   166,     0,     0,   168,   169,   170,
       0,     0,   167,     0,   110,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    64,    25,    27,    29,    31,     0,
       0,     0,     0,     0,    15,     9,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     6,     5,    45,     4,    12,    11,
      18,     7,    24,    73,    76,    74,    80,   118,   126,   125,
       0,     0,   134,     0,     0,     0,   106,   105,     0,   205,
     206,     0,   107,   108,     0,   116,   208,   111,   112,     0,
     121,   122,     0,     0,     0,     0,     0,     0,     0,     0,
      52,    53,    54,    62,     0,    64,    66,     0,    26,    28,
      30,    32,   188,    33,   189,     0,    14,   209,   210,   211,
     212,   171,   212,   173,   212,   175,   215,   123,    72,   202,
       0,   177,   178,   179,   180,   181,   184,     0,    86,   162,
       0,    85,    84,    82,    83,   155,   154,     0,   160,     0,
       0,     8,     0,     0,     0,     0,     0,     0,     0,     0,
      77,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    75,     0,     0,   119,
     120,     0,     0,   140,     0,     0,     0,     0,     0,     0,
     164,     0,    13,    51,     0,   109,   190,     0,     0,   117,
     114,   113,     0,   194,     0,     0,     0,    56,    56,     0,
      36,     0,    38,     0,     0,     0,    63,   212,     0,    46,
       0,     0,   187,     0,     0,     0,    48,     0,     0,     0,
       0,     0,     0,     0,   136,     0,     0,    87,   163,     0,
     157,   156,   161,    10,    19,    20,    21,    22,    23,    69,
      70,    71,    79,   104,   101,   100,    99,    98,    97,    94,
      96,    95,    93,    92,    89,   102,    88,    90,    91,    78,
       0,    81,   130,   129,     0,     0,   138,     0,   141,     0,
     143,   133,   153,   152,   165,   207,   191,   192,     0,   115,
     200,     0,   195,     0,   196,     0,    55,    58,    58,    37,
      39,    60,     0,    42,    62,     0,     0,     0,    47,    67,
      65,    16,    17,     0,   172,   213,   174,   176,   124,   216,
     203,   204,     0,   182,     0,   185,     0,     0,     0,     0,
       0,   127,     0,     0,   139,   142,   193,   201,   198,     0,
     197,     0,     0,    34,    35,    61,     0,    63,    43,     0,
      40,     0,     0,   214,   217,   135,   183,   186,   158,     0,
     103,   131,     0,   128,   137,   199,     0,    59,    62,     0,
      68,     0,   159,   132,    57,     0,    41,    49,     0,     0,
      44,    50
};

/* YYPGOTO[NTERM-NUM].  */
static const yytype_int16 yypgoto[] =
{
    -309,  -309,   250,  -309,    -5,   232,  -309,  -309,  -309,   233,
    -309,   -28,   123,    37,  -217,  -308,   207,  -309,    -3,    -9,
    -309,    80,   127,   -45,  -309,   -73,  -309,   145,   252,   241,
       3,  -103,  -309
};

/* YYDEFGOTO[NTERM-NUM].  */
static const yytype_int16 yydefgoto[] =
{
       0,     1,     2,     3,    66,    67,    68,    69,    70,    71,
     114,   103,   307,   353,   224,   225,   117,   231,   216,    73,
      74,    75,    76,    77,    78,    82,    79,   141,    93,    98,
     325,   237,   240
};

/* YYTABLE[YYPACT[STATE-NUM]] -- What to do in state STATE-NUM.  If
   positive, shift that token.  If negative, reduce the rule whose
   number is the opposite.  If YYTABLE_NINF, syntax error.  */
static const yytype_int16 yytable[] =
{
      72,   104,   106,   108,   137,   193,   356,    87,   127,   128,
     129,   317,    92,    83,    85,    97,   127,   128,   129,    96,
     127,   128,   129,   127,   128,   129,   139,    80,   282,   238,
       4,   239,   118,    84,   122,   123,   124,   125,   109,   127,
     128,   129,   127,   128,   129,    88,    80,   138,    81,   131,
     133,   135,    94,   191,   150,   127,   128,   129,   139,   157,
     159,   127,   128,   129,   167,   168,   169,   192,   244,    80,
     385,   364,   145,   189,   190,   319,   115,   196,   197,    99,
     198,   199,   201,   102,   205,    72,   209,   181,   204,   211,
     243,   207,   183,   320,    96,    86,   214,   116,   217,   218,
     283,   220,    80,   222,   252,   233,   234,   110,   111,   112,
     226,   105,   232,   107,   229,   140,   191,   228,   286,   116,
     324,   236,   284,   285,   316,   167,   168,   169,   326,    65,
     130,   119,   327,   132,   161,   359,   148,   242,   151,   152,
     153,   154,   379,   351,   352,   113,   134,   140,   179,   180,
     181,   120,   227,   100,   101,   183,   167,   168,   169,   254,
     255,   256,   257,   258,   259,   260,   261,   167,   168,   169,
     171,   172,   173,   174,   175,   176,   177,   178,   179,   180,
     181,   167,   168,   169,   182,   183,   167,   168,   169,   287,
     180,   181,   121,   126,   248,   329,   183,   142,   143,   144,
     146,   299,   170,   188,   223,   298,   294,   184,   185,   301,
     235,   191,   305,   245,   309,   247,   310,   249,   253,   313,
     312,   291,   246,   288,   323,   318,   293,   314,   338,   169,
     321,   322,   177,   178,   179,   180,   181,   184,   185,   330,
     332,   183,   334,   336,   339,   187,   337,   340,   184,   185,
     262,   263,   264,   265,   266,   267,   268,   269,   271,   272,
     273,   274,   275,   276,   277,   278,   279,   280,   281,   345,
     162,   163,   164,   165,   166,   152,   167,   168,   169,   183,
     361,   342,   343,   173,   174,   175,   176,   177,   178,   179,
     180,   181,   362,   184,   185,   363,   183,   167,   168,   169,
     349,   378,   174,   175,   176,   177,   178,   179,   180,   181,
     358,   357,   360,   389,   183,   160,   344,   250,   381,   388,
     202,   203,   230,   376,   171,   172,   173,   174,   175,   176,
     177,   178,   179,   180,   181,   369,   251,   372,   182,   183,
     215,   308,   167,   168,   169,   354,   208,   377,   184,   185,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,     0,    17,    18,    19,   184,   185,     0,     0,
       0,   384,     0,     0,   386,   357,   387,    21,    22,    23,
      24,    25,   365,   390,   391,     0,   167,   168,   169,     0,
       0,   184,   185,     0,    26,    27,     0,   186,     0,   187,
     176,   177,   178,   179,   180,   181,    34,     0,     0,     0,
     183,    39,     0,     0,     0,    41,   167,   168,   169,   370,
       0,     0,    46,    47,    48,    49,   368,     0,     0,    50,
      51,    52,    53,    54,    55,    56,     0,     0,     0,    57,
       0,   380,   175,   176,   177,   178,   179,   180,   181,    58,
      59,    60,    61,   183,     0,     0,   374,     0,     0,     0,
      62,    63,   184,   185,     0,     0,   158,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    15,    16,     0,
      17,    18,    19,     0,   167,   168,   169,     0,     0,    89,
      90,   167,   168,   169,    21,    22,    23,    24,    25,   167,
     168,   169,     0,     0,     0,   184,   185,   167,   168,   169,
       0,    26,    27,   172,   173,   174,   175,   176,   177,   178,
     179,   180,   181,    34,   382,     0,    -1,   183,    39,     0,
     296,     0,    41,   167,   168,   169,     0,     0,   302,    46,
      47,    48,    49,     0,     0,   290,    50,    51,    52,    53,
      54,    55,    56,     0,     0,     0,    57,   167,   168,   169,
      91,   167,   168,   169,     0,     0,    58,    59,    60,    61,
       0,     0,   306,     0,     0,     0,     0,    62,    63,   184,
     185,     0,   206,     5,     6,     7,     8,     9,    10,    11,
      12,    13,    14,    15,    16,   292,    17,    18,    19,     0,
     315,   167,   168,   169,   212,     0,   167,   168,   169,     0,
      21,    22,    23,    24,    25,   167,   168,   169,     0,     0,
     167,   168,   169,   167,   168,   169,     0,    26,    27,     0,
     167,   168,   169,     0,   167,   168,   169,     0,     0,    34,
     346,   167,   168,   169,    39,   347,     0,     0,    41,   167,
     168,   169,     0,     0,   350,    46,    47,    48,    49,   355,
       0,   295,    50,    51,    52,    53,    54,    55,    56,   366,
       0,     0,    57,   367,     0,     0,   167,   168,   169,     0,
     373,     0,    58,    59,    60,    61,     0,     0,   375,     0,
       0,     0,     0,    62,    63,     0,    65,     0,   213,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    15,
      16,     0,    17,    18,    19,   383,   167,   168,   169,     0,
       0,     0,     0,     0,     0,     0,    21,    22,    23,    24,
      25,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    26,    27,     0,     0,     0,     0,     0,
       0,     0,     0,     0,   331,    34,     0,     0,     0,     0,
      39,     0,     0,     0,    41,     0,     0,     0,     0,     0,
       0,    46,    47,    48,    49,     0,     0,     0,    50,    51,
      52,    53,    54,    55,    56,     0,     0,     0,    57,     0,
       0,     0,     0,     0,     0,   155,     0,     0,    58,    59,
      60,    61,     0,     0,     0,     0,     0,     0,     0,    62,
      63,     0,     0,     0,   156,     5,     6,     7,     8,     9,
      10,    11,    12,    13,    14,    15,    16,     0,    17,    18,
      19,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    21,    22,    23,    24,    25,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    26,
      27,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    34,     0,     0,     0,     0,    39,     0,     0,     0,
      41,     0,     0,     0,     0,     0,     0,    46,    47,    48,
      49,     0,     0,     0,    50,    51,    52,    53,    54,    55,
      56,     0,     0,     0,    57,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    58,    59,    60,    61,     0,     0,
     303,     0,     0,     0,     0,    62,    63,     0,     0,     0,
     304,     5,     6,     7,     8,     9,    10,    11,    12,    13,
      14,    15,    16,     0,    17,    18,    19,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    21,    22,
      23,    24,    25,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    26,    27,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    34,     0,     0,
       0,     0,    39,     0,     0,     0,    41,     0,     0,     0,
       0,     0,     0,    46,    47,    48,    49,     0,     0,     0,
      50,    51,    52,    53,    54,    55,    56,     0,     0,     0,
      57,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      58,    59,    60,    61,     0,     0,     0,     0,     0,     0,
       0,    62,    63,     0,     0,     0,   200,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    15,    16,     0,
      17,    18,    19,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    21,    22,    23,    24,    25,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    26,    27,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    34,     0,     0,     0,     0,    39,     0,
       0,     0,    41,     0,     0,     0,     0,     0,     0,    46,
      47,    48,    49,     0,     0,     0,    50,    51,    52,    53,
      54,    55,    56,     0,     0,     0,    57,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    58,    59,    60,    61,
       0,     0,     0,     0,     0,     0,     0,    62,    63,     0,
       0,     0,   219,     5,     6,     7,     8,     9,    10,    11,
      12,    13,    14,    15,    16,     0,    17,    18,    19,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      21,    22,    23,    24,    25,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    26,    27,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    34,
       0,     0,     0,     0,    39,     0,     0,     0,    41,     0,
       0,     0,     0,     0,     0,    46,    47,    48,    49,     0,
       0,     0,    50,    51,    52,    53,    54,    55,    56,     0,
       0,     0,    57,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    58,    59,    60,    61,     0,     0,     0,     0,
       0,     0,     0,    62,    63,     0,     0,     0,   221,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    15,
      16,     0,    17,    18,    19,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    21,    22,    23,    24,
      25,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    26,    27,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    34,     0,     0,     0,     0,
      39,     0,     0,     0,    41,     0,     0,     0,     0,     0,
       0,    46,    47,    48,    49,     0,     0,     0,    50,    51,
      52,    53,    54,    55,    56,     0,     0,     0,    57,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    58,    59,
      60,    61,     0,     0,     0,     0,     0,     0,     0,    62,
      63,     0,     0,     0,   297,     5,     6,     7,     8,     9,
      10,    11,    12,    13,    14,    15,    16,     0,    17,    18,
      19,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    21,    22,    23,    24,    25,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    26,
      27,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    34,     0,     0,     0,     0,    39,     0,     0,     0,
      41,     0,     0,     0,     0,     0,     0,    46,    47,    48,
      49,     0,     0,     0,    50,    51,    52,    53,    54,    55,
      56,     0,     0,     0,    57,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    58,    59,    60,    61,     0,     0,
       0,     0,     0,     0,     0,    62,    63,     0,     0,     0,
     300,     5,     6,     7,     8,     9,    10,    11,    12,    13,
      14,    15,    16,     0,    17,    18,    19,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    21,    22,
      23,    24,    25,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    26,    27,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    34,     0,     0,
       0,     0,    39,     0,     0,     0,    41,     0,     0,     0,
       0,     0,     0,    46,    47,    48,    49,     0,     0,     0,
      50,    51,    52,    53,    54,    55,    56,     0,     0,     0,
      57,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      58,    59,    60,    61,     0,     0,     0,     0,     0,     0,
       0,    62,    63,     0,     0,     0,   311,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    15,    16,     0,
      17,    18,    19,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    21,    22,    23,    24,    25,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    26,    27,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    34,     0,     0,     0,     0,    39,     0,
       0,     0,    41,     0,     0,     0,     0,     0,     0,    46,
      47,    48,    49,     0,     0,     0,    50,    51,    52,    53,
      54,    55,    56,     0,     0,     0,    57,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    58,    59,    60,    61,
       0,     0,     0,     0,     0,     0,     0,    62,    63,     0,
       0,     0,   333,     5,     6,     7,     8,     9,    10,    11,
      12,    13,    14,    15,    16,     0,    17,    18,    19,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      21,    22,    23,    24,    25,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    26,    27,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    34,
       0,     0,     0,     0,    39,     0,     0,     0,    41,     0,
       0,     0,     0,     0,     0,    46,    47,    48,    49,     0,
       0,     0,    50,    51,    52,    53,    54,    55,    56,     0,
       0,     0,    57,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    58,    59,    60,    61,     0,     0,     0,     0,
       0,     0,     0,    62,    63,     0,     0,     0,   335,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    15,
      16,     0,    17,    18,    19,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    21,    22,    23,    24,
      25,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    26,    27,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    34,     0,     0,     0,     0,
      39,     0,     0,     0,    41,     0,     0,     0,     0,     0,
       0,    46,    47,    48,    49,     0,     0,     0,    50,    51,
      52,    53,    54,    55,    56,     0,     0,     0,    57,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    58,    59,
      60,    61,     0,     0,     0,     0,     0,     0,     0,    62,
      63,     0,     0,     0,   341,     5,     6,     7,     8,     9,
      10,    11,    12,    13,    14,    15,    16,     0,    17,    18,
      19,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    21,    22,    23,    24,    25,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    26,
      27,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    34,     0,     0,     0,     0,    39,     0,     0,     0,
      41,     0,     0,     0,     0,     0,     0,    46,    47,    48,
      49,     0,     0,     0,    50,    51,    52,    53,    54,    55,
      56,     0,     0,     0,    57,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    58,    59,    60,    61,     0,     0,
       0,     0,     0,     0,     0,    62,    63,     0,     0,     0,
     348,     5,     6,     7,     8,     9,    10,    11,    12,    13,
      14,    15,    16,     0,    17,    18,    19,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    21,    22,
      23,    24,    25,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    26,    27,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    34,     0,     0,
       0,     0,    39,     0,     0,     0,    41,     0,     0,     0,
       0,     0,     0,    46,    47,    48,    49,     0,     0,     0,
      50,    51,    52,    53,    54,    55,    56,     0,     0,     0,
      57,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      58,    59,    60,    61,     0,     0,     0,     0,     0,     0,
       0,    62,    63,     0,     0,     0,   371,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,     0,     0,     0,
      17,    18,    19,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    22,    23,     0,    25,     0,
       0,     0,     0,     0,     0,     0,   171,   172,   173,   174,
     175,   176,   177,   178,   179,   180,   181,     0,     0,     0,
     182,   183,     0,    34,     0,     0,     0,     0,    39,     0,
       0,     0,    41,     0,     0,     0,     0,     0,     0,    46,
      47,    48,     0,     0,     0,     0,     0,    51,    52,    53,
      54,    55,     0,     0,     0,     0,    57,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    15,    16,     0,
      17,    18,    19,   184,   185,     0,     0,    62,    63,     0,
       0,   187,   328,     0,    21,    22,    23,    24,    25,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    26,    27,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    34,     0,     0,     0,     0,    39,     0,
       0,     0,    41,     0,     0,     0,     0,     0,     0,    46,
      47,    48,    49,     0,     0,     0,    50,    51,    52,    53,
      54,    55,    56,     0,     0,     0,    57,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    58,    59,    60,    61,
       0,     0,     0,     0,     0,     0,     0,    62,    63,     0,
       0,   149,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,    15,    16,     0,    17,    18,    19,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    20,     0,    21,
      22,    23,    24,    25,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    26,    27,     0,     0,
      28,    29,    30,    31,    32,     0,     0,    33,    34,    35,
      36,    37,    38,    39,    40,     0,     0,    41,    42,     0,
       0,    43,    44,    45,    46,    47,    48,    49,     0,     0,
       0,    50,    51,    52,    53,    54,    55,    56,     0,     0,
       0,    57,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    58,    59,    60,    61,     0,     0,     0,     0,     0,
       0,     0,    62,    63,    64,    65,     5,     6,     7,     8,
       9,    10,    11,    12,    13,    14,    15,    16,     0,    17,
      18,    19,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    20,     0,    21,    22,    23,    24,    25,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      26,    27,     0,     0,    28,    29,    30,    31,    32,     0,
       0,    33,    34,    35,    36,    37,    38,    39,    40,     0,
       0,    41,    42,     0,     0,    43,    44,     0,    46,    47,
      48,    49,     0,     0,     0,    50,    51,    52,    53,    54,
      55,    56,     0,     0,     0,    57,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    58,    59,    60,    61,     0,
       0,     0,     0,     0,     0,     0,    62,    63,     0,    65,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,     0,    17,    18,    19,     0,     0,     0,     0,
       0,    95,     0,     0,     0,     0,     0,    21,    22,    23,
      24,    25,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    26,    27,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    34,     0,     0,     0,
       0,    39,     0,     0,     0,    41,     0,     0,     0,     0,
       0,     0,    46,    47,    48,    49,     0,     0,     0,     0,
      51,    52,    53,    54,    55,    56,     0,     0,     0,    57,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    58,
      59,    60,    61,     0,     0,     0,     0,     0,     0,     0,
      62,    63,     0,    65,     5,     6,     7,     8,     9,    10,
      11,    12,    13,    14,    15,    16,     0,    17,    18,    19,
       0,     0,     0,     0,     0,     0,    89,    90,     0,     0,
       0,    21,    22,    23,    24,    25,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    26,    27,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      34,     0,     0,     0,     0,    39,     0,     0,     0,    41,
       0,     0,     0,     0,     0,     0,    46,    47,    48,    49,
       0,     0,     0,     0,    51,    52,    53,    54,    55,    56,
       0,     0,     0,    57,     0,     0,     0,    91,     0,     0,
       0,     0,     0,    58,    59,    60,    61,     0,     0,     0,
       0,     0,     0,     0,    62,    63,     5,     6,     7,     8,
       9,    10,    11,    12,    13,    14,    15,    16,     0,    17,
      18,    19,     0,     0,   194,     0,     0,     0,     0,     0,
       0,     0,     0,    21,    22,    23,    24,    25,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      26,    27,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    34,     0,     0,     0,     0,    39,     0,     0,
       0,    41,     0,     0,     0,     0,     0,     0,    46,    47,
      48,    49,     0,     0,     0,    50,    51,    52,    53,    54,
      55,    56,     0,     0,     0,    57,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    58,   195,    60,    61,     0,
       0,     0,     0,     0,     0,     0,    62,    63,     5,     6,
       7,     8,     9,    10,    11,    12,    13,    14,    15,    16,
       0,    17,    18,    19,     0,     0,     0,   241,     0,     0,
       0,     0,     0,     0,     0,    21,    22,    23,    24,    25,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    26,    27,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    34,     0,     0,     0,     0,    39,
       0,     0,     0,    41,     0,     0,     0,     0,     0,     0,
      46,    47,    48,    49,     0,     0,     0,    50,    51,    52,
      53,    54,    55,    56,     0,     0,     0,    57,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    58,    59,    60,
      61,     0,     0,     0,     0,     0,     0,     0,    62,    63,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,     0,    17,    18,    19,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    21,    22,    23,
      24,    25,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    26,    27,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    34,     0,     0,     0,
       0,    39,     0,     0,     0,    41,     0,     0,     0,     0,
       0,     0,    46,    47,    48,    49,     0,     0,     0,    50,
      51,    52,    53,    54,    55,    56,     0,     0,     0,    57,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    58,
      59,    60,    61,     0,     0,     0,     0,     0,     0,     0,
      62,    63,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,    15,    16,     0,    17,    18,    19,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    21,
      22,    23,    24,    25,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    26,    27,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    34,     0,
       0,     0,     0,    39,     0,     0,     0,    41,     0,     0,
       0,     0,     0,     0,    46,    47,    48,    49,     0,     0,
       0,     0,    51,    52,    53,    54,    55,    56,   147,     0,
       0,    57,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    58,    59,    60,    61,     0,     0,     0,     0,     0,
       0,     0,    62,    63,     5,     6,     7,     8,     9,    10,
      11,    12,    13,    14,    15,    16,     0,    17,    18,    19,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,    21,    22,    23,    24,    25,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    26,    27,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      34,     0,     0,     0,     0,    39,     0,     0,     0,    41,
       0,     0,     0,     0,     0,     0,    46,    47,    48,    49,
       0,     0,     0,     0,    51,    52,    53,    54,    55,    56,
       0,     0,     0,    57,     0,     0,     0,     0,     0,     0,
       0,     0,     0,    58,    59,    60,    61,     0,     0,   210,
       0,     0,     0,     0,    62,    63,     5,     6,     7,     8,
       9,    10,    11,    12,    13,    14,    15,    16,     0,    17,
      18,    19,     0,     0,     0,     0,   270,     0,     0,     0,
       0,     0,     0,    21,    22,    23,    24,    25,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      26,    27,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    34,     0,     0,     0,     0,    39,     0,     0,
       0,    41,     0,     0,     0,     0,     0,     0,    46,    47,
      48,    49,     0,     0,     0,     0,    51,    52,    53,    54,
      55,    56,     0,     0,     0,    57,     0,     0,     0,     0,
       0,     0,     0,     0,     0,    58,    59,    60,    61,     0,
       0,     0,     0,     0,     0,     0,    62,    63,     5,     6,
       7,     8,     9,    10,    11,    12,    13,    14,    15,    16,
       0,    17,    18,    19,     0,     0,   289,     0,     0,     0,
       0,     0,     0,     0,     0,    21,    22,    23,    24,    25,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    26,    27,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    34,     0,     0,     0,     0,    39,
       0,     0,     0,    41,     0,     0,     0,     0,     0,     0,
      46,    47,    48,    49,     0,     0,     0,     0,    51,    52,
      53,    54,    55,    56,     0,     0,     0,    57,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    58,    59,    60,
      61,     0,     0,     0,     0,     0,     0,     0,    62,    63,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,     0,    17,    18,    19,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,    21,    22,    23,
      24,    25,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    26,    27,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    34,     0,     0,     0,
       0,    39,     0,     0,     0,    41,     0,     0,     0,     0,
       0,     0,    46,    47,    48,    49,     0,     0,     0,     0,
      51,    52,    53,    54,    55,    56,     0,     0,     0,    57,
       0,     0,     0,     0,     0,     0,     0,     0,     0,    58,
      59,    60,    61,     0,     0,     0,     0,     0,     0,     0,
      62,    63,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,     0,     0,     0,    17,    18,    19,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      22,    23,     0,    25,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,    26,    27,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    34,     0,
       0,     0,     0,    39,     0,     0,     0,    41,     0,     0,
       0,     0,     0,     0,    46,    47,    48,    49,     0,     0,
       0,     0,    51,    52,    53,    54,    55,     0,     0,     0,
       0,    57,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,     0,     0,     0,    17,    18,    19,     0,     0,
       0,     0,    62,    63,     0,     0,     0,     0,     0,     0,
      22,    23,     0,    25,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,    34,     0,
       0,     0,     0,    39,     0,     0,     0,    41,     0,     0,
       0,     0,     0,     0,    46,    47,    48,     0,     0,     0,
       0,     0,    51,    52,    53,    54,    55,     0,     0,     0,
       0,    57,     0,     0,     0,     0,   136,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,    62,    63
};

static const yytype_int16 yycheck[] =
{
       3,    29,    30,    31,    49,    78,   314,    16,     6,     7,
       8,   228,    21,    94,   113,    24,     6,     7,     8,    24,
       6,     7,     8,     6,     7,     8,     6,    93,    19,   132,
       0,   134,    35,   114,    39,    40,    41,    42,     6,     6,
       7,     8,     6,     7,     8,   109,    93,    50,   114,    46,
      47,    48,   113,    90,    57,     6,     7,     8,     6,    62,
      63,     6,     7,     8,    79,    80,    81,   114,   141,    93,
     378,   108,    20,    47,    48,   100,    15,    80,    81,   113,
      83,    84,    85,   113,    93,    88,    95,    45,    91,    98,
     114,    94,    50,   118,    99,    15,    99,    98,   103,   104,
      91,   106,    93,   108,   119,    66,    67,    75,    76,    77,
     113,   113,   117,   113,   115,    95,    90,   114,   191,    98,
     118,   126,   113,   114,   227,    79,    80,    81,   118,   116,
      97,    27,   118,    97,   115,   118,    56,   140,    58,    59,
      60,    61,   359,    56,    57,   113,    97,    95,    43,    44,
      45,    27,    97,    26,    27,    50,    79,    80,    81,   162,
     163,   164,   165,   166,   167,   168,   169,    79,    80,    81,
      35,    36,    37,    38,    39,    40,    41,    42,    43,    44,
      45,    79,    80,    81,    49,    50,    79,    80,    81,   192,
      44,    45,    27,    29,   117,   240,    50,    52,    53,    54,
      55,   210,   108,    46,   113,   208,   118,   102,   103,   212,
      70,    90,   215,   113,   219,    20,   221,   114,   117,   224,
     223,   119,   113,   117,   113,   230,   119,   115,   114,    81,
     233,   234,    41,    42,    43,    44,    45,   102,   103,   117,
     243,    50,   245,   246,   109,   110,   249,   113,   102,   103,
     170,   171,   172,   173,   174,   175,   176,   177,   178,   179,
     180,   181,   182,   183,   184,   185,   186,   187,   188,   117,
      51,    52,    53,    54,    55,   195,    79,    80,    81,    50,
     101,   284,   285,    37,    38,    39,    40,    41,    42,    43,
      44,    45,     6,   102,   103,   108,    50,    79,    80,    81,
     303,   115,    38,    39,    40,    41,    42,    43,    44,    45,
     315,   314,   317,    71,    50,    65,   119,    99,   118,   118,
      88,    88,   115,   351,    35,    36,    37,    38,    39,    40,
      41,    42,    43,    44,    45,   338,   118,   340,    49,    50,
      99,   218,    79,    80,    81,   308,    94,   352,   102,   103,
       3,     4,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,    -1,    16,    17,    18,   102,   103,    -1,    -1,
      -1,   376,    -1,    -1,   379,   378,   381,    30,    31,    32,
      33,    34,   119,   388,   389,    -1,    79,    80,    81,    -1,
      -1,   102,   103,    -1,    47,    48,    -1,   108,    -1,   110,
      40,    41,    42,    43,    44,    45,    59,    -1,    -1,    -1,
      50,    64,    -1,    -1,    -1,    68,    79,    80,    81,   339,
      -1,    -1,    75,    76,    77,    78,   119,    -1,    -1,    82,
      83,    84,    85,    86,    87,    88,    -1,    -1,    -1,    92,
      -1,   361,    39,    40,    41,    42,    43,    44,    45,   102,
     103,   104,   105,    50,    -1,    -1,   119,    -1,    -1,    -1,
     113,   114,   102,   103,    -1,    -1,   119,     3,     4,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    -1,
      16,    17,    18,    -1,    79,    80,    81,    -1,    -1,    25,
      26,    79,    80,    81,    30,    31,    32,    33,    34,    79,
      80,    81,    -1,    -1,    -1,   102,   103,    79,    80,    81,
      -1,    47,    48,    36,    37,    38,    39,    40,    41,    42,
      43,    44,    45,    59,   119,    -1,    49,    50,    64,    -1,
     118,    -1,    68,    79,    80,    81,    -1,    -1,   118,    75,
      76,    77,    78,    -1,    -1,   117,    82,    83,    84,    85,
      86,    87,    88,    -1,    -1,    -1,    92,    79,    80,    81,
      96,    79,    80,    81,    -1,    -1,   102,   103,   104,   105,
      -1,    -1,   118,    -1,    -1,    -1,    -1,   113,   114,   102,
     103,    -1,   118,     3,     4,     5,     6,     7,     8,     9,
      10,    11,    12,    13,    14,   117,    16,    17,    18,    -1,
     118,    79,    80,    81,    24,    -1,    79,    80,    81,    -1,
      30,    31,    32,    33,    34,    79,    80,    81,    -1,    -1,
      79,    80,    81,    79,    80,    81,    -1,    47,    48,    -1,
      79,    80,    81,    -1,    79,    80,    81,    -1,    -1,    59,
     118,    79,    80,    81,    64,   118,    -1,    -1,    68,    79,
      80,    81,    -1,    -1,   118,    75,    76,    77,    78,   118,
      -1,   117,    82,    83,    84,    85,    86,    87,    88,   118,
      -1,    -1,    92,   118,    -1,    -1,    79,    80,    81,    -1,
     118,    -1,   102,   103,   104,   105,    -1,    -1,   118,    -1,
      -1,    -1,    -1,   113,   114,    -1,   116,    -1,   118,     3,
       4,     5,     6,     7,     8,     9,    10,    11,    12,    13,
      14,    -1,    16,    17,    18,   118,    79,    80,    81,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    30,    31,    32,    33,
      34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    47,    48,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,   117,    59,    -1,    -1,    -1,    -1,
      64,    -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,
      -1,    75,    76,    77,    78,    -1,    -1,    -1,    82,    83,
      84,    85,    86,    87,    88,    -1,    -1,    -1,    92,    -1,
      -1,    -1,    -1,    -1,    -1,    99,    -1,    -1,   102,   103,
     104,   105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,
     114,    -1,    -1,    -1,   118,     3,     4,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    -1,    16,    17,
      18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    30,    31,    32,    33,    34,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,
      48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    59,    -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,
      68,    -1,    -1,    -1,    -1,    -1,    -1,    75,    76,    77,
      78,    -1,    -1,    -1,    82,    83,    84,    85,    86,    87,
      88,    -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,   102,   103,   104,   105,    -1,    -1,
     108,    -1,    -1,    -1,    -1,   113,   114,    -1,    -1,    -1,
     118,     3,     4,     5,     6,     7,     8,     9,    10,    11,
      12,    13,    14,    -1,    16,    17,    18,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    30,    31,
      32,    33,    34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    47,    48,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,
      -1,    -1,    64,    -1,    -1,    -1,    68,    -1,    -1,    -1,
      -1,    -1,    -1,    75,    76,    77,    78,    -1,    -1,    -1,
      82,    83,    84,    85,    86,    87,    88,    -1,    -1,    -1,
      92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
     102,   103,   104,   105,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,   113,   114,    -1,    -1,    -1,   118,     3,     4,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    -1,
      16,    17,    18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    30,    31,    32,    33,    34,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    47,    48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,    64,    -1,
      -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,    75,
      76,    77,    78,    -1,    -1,    -1,    82,    83,    84,    85,
      86,    87,    88,    -1,    -1,    -1,    92,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,   102,   103,   104,   105,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,   114,    -1,
      -1,    -1,   118,     3,     4,     5,     6,     7,     8,     9,
      10,    11,    12,    13,    14,    -1,    16,    17,    18,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      30,    31,    32,    33,    34,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,    48,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,
      -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,    68,    -1,
      -1,    -1,    -1,    -1,    -1,    75,    76,    77,    78,    -1,
      -1,    -1,    82,    83,    84,    85,    86,    87,    88,    -1,
      -1,    -1,    92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,   102,   103,   104,   105,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,   113,   114,    -1,    -1,    -1,   118,     3,
       4,     5,     6,     7,     8,     9,    10,    11,    12,    13,
      14,    -1,    16,    17,    18,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    30,    31,    32,    33,
      34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    47,    48,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,
      64,    -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,
      -1,    75,    76,    77,    78,    -1,    -1,    -1,    82,    83,
      84,    85,    86,    87,    88,    -1,    -1,    -1,    92,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,   103,
     104,   105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,
     114,    -1,    -1,    -1,   118,     3,     4,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    -1,    16,    17,
      18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    30,    31,    32,    33,    34,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,
      48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    59,    -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,
      68,    -1,    -1,    -1,    -1,    -1,    -1,    75,    76,    77,
      78,    -1,    -1,    -1,    82,    83,    84,    85,    86,    87,
      88,    -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,   102,   103,   104,   105,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,   113,   114,    -1,    -1,    -1,
     118,     3,     4,     5,     6,     7,     8,     9,    10,    11,
      12,    13,    14,    -1,    16,    17,    18,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    30,    31,
      32,    33,    34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    47,    48,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,
      -1,    -1,    64,    -1,    -1,    -1,    68,    -1,    -1,    -1,
      -1,    -1,    -1,    75,    76,    77,    78,    -1,    -1,    -1,
      82,    83,    84,    85,    86,    87,    88,    -1,    -1,    -1,
      92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
     102,   103,   104,   105,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,   113,   114,    -1,    -1,    -1,   118,     3,     4,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    -1,
      16,    17,    18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    30,    31,    32,    33,    34,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    47,    48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,    64,    -1,
      -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,    75,
      76,    77,    78,    -1,    -1,    -1,    82,    83,    84,    85,
      86,    87,    88,    -1,    -1,    -1,    92,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,   102,   103,   104,   105,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,   114,    -1,
      -1,    -1,   118,     3,     4,     5,     6,     7,     8,     9,
      10,    11,    12,    13,    14,    -1,    16,    17,    18,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      30,    31,    32,    33,    34,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,    48,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,
      -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,    68,    -1,
      -1,    -1,    -1,    -1,    -1,    75,    76,    77,    78,    -1,
      -1,    -1,    82,    83,    84,    85,    86,    87,    88,    -1,
      -1,    -1,    92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,   102,   103,   104,   105,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,   113,   114,    -1,    -1,    -1,   118,     3,
       4,     5,     6,     7,     8,     9,    10,    11,    12,    13,
      14,    -1,    16,    17,    18,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    30,    31,    32,    33,
      34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    47,    48,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,
      64,    -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,
      -1,    75,    76,    77,    78,    -1,    -1,    -1,    82,    83,
      84,    85,    86,    87,    88,    -1,    -1,    -1,    92,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,   103,
     104,   105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,
     114,    -1,    -1,    -1,   118,     3,     4,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    -1,    16,    17,
      18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    30,    31,    32,    33,    34,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,
      48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    59,    -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,
      68,    -1,    -1,    -1,    -1,    -1,    -1,    75,    76,    77,
      78,    -1,    -1,    -1,    82,    83,    84,    85,    86,    87,
      88,    -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,   102,   103,   104,   105,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,   113,   114,    -1,    -1,    -1,
     118,     3,     4,     5,     6,     7,     8,     9,    10,    11,
      12,    13,    14,    -1,    16,    17,    18,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    30,    31,
      32,    33,    34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    47,    48,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,
      -1,    -1,    64,    -1,    -1,    -1,    68,    -1,    -1,    -1,
      -1,    -1,    -1,    75,    76,    77,    78,    -1,    -1,    -1,
      82,    83,    84,    85,    86,    87,    88,    -1,    -1,    -1,
      92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
     102,   103,   104,   105,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,   113,   114,    -1,    -1,    -1,   118,     3,     4,     5,
       6,     7,     8,     9,    10,    11,    12,    -1,    -1,    -1,
      16,    17,    18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    31,    32,    -1,    34,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    35,    36,    37,    38,
      39,    40,    41,    42,    43,    44,    45,    -1,    -1,    -1,
      49,    50,    -1,    59,    -1,    -1,    -1,    -1,    64,    -1,
      -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,    75,
      76,    77,    -1,    -1,    -1,    -1,    -1,    83,    84,    85,
      86,    87,    -1,    -1,    -1,    -1,    92,     3,     4,     5,
       6,     7,     8,     9,    10,    11,    12,    13,    14,    -1,
      16,    17,    18,   102,   103,    -1,    -1,   113,   114,    -1,
      -1,   110,   118,    -1,    30,    31,    32,    33,    34,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    47,    48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,    64,    -1,
      -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,    75,
      76,    77,    78,    -1,    -1,    -1,    82,    83,    84,    85,
      86,    87,    88,    -1,    -1,    -1,    92,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,   102,   103,   104,   105,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,   114,    -1,
      -1,   117,     3,     4,     5,     6,     7,     8,     9,    10,
      11,    12,    13,    14,    -1,    16,    17,    18,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    28,    -1,    30,
      31,    32,    33,    34,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    47,    48,    -1,    -1,
      51,    52,    53,    54,    55,    -1,    -1,    58,    59,    60,
      61,    62,    63,    64,    65,    -1,    -1,    68,    69,    -1,
      -1,    72,    73,    74,    75,    76,    77,    78,    -1,    -1,
      -1,    82,    83,    84,    85,    86,    87,    88,    -1,    -1,
      -1,    92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,   102,   103,   104,   105,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,   113,   114,   115,   116,     3,     4,     5,     6,
       7,     8,     9,    10,    11,    12,    13,    14,    -1,    16,
      17,    18,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    28,    -1,    30,    31,    32,    33,    34,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      47,    48,    -1,    -1,    51,    52,    53,    54,    55,    -1,
      -1,    58,    59,    60,    61,    62,    63,    64,    65,    -1,
      -1,    68,    69,    -1,    -1,    72,    73,    -1,    75,    76,
      77,    78,    -1,    -1,    -1,    82,    83,    84,    85,    86,
      87,    88,    -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,   102,   103,   104,   105,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,   113,   114,    -1,   116,
       3,     4,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,    -1,    16,    17,    18,    -1,    -1,    -1,    -1,
      -1,    24,    -1,    -1,    -1,    -1,    -1,    30,    31,    32,
      33,    34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    47,    48,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,
      -1,    64,    -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,
      -1,    -1,    75,    76,    77,    78,    -1,    -1,    -1,    -1,
      83,    84,    85,    86,    87,    88,    -1,    -1,    -1,    92,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,
     103,   104,   105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
     113,   114,    -1,   116,     3,     4,     5,     6,     7,     8,
       9,    10,    11,    12,    13,    14,    -1,    16,    17,    18,
      -1,    -1,    -1,    -1,    -1,    -1,    25,    26,    -1,    -1,
      -1,    30,    31,    32,    33,    34,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,    48,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      59,    -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,    68,
      -1,    -1,    -1,    -1,    -1,    -1,    75,    76,    77,    78,
      -1,    -1,    -1,    -1,    83,    84,    85,    86,    87,    88,
      -1,    -1,    -1,    92,    -1,    -1,    -1,    96,    -1,    -1,
      -1,    -1,    -1,   102,   103,   104,   105,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,   113,   114,     3,     4,     5,     6,
       7,     8,     9,    10,    11,    12,    13,    14,    -1,    16,
      17,    18,    -1,    -1,    21,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    30,    31,    32,    33,    34,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      47,    48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    59,    -1,    -1,    -1,    -1,    64,    -1,    -1,
      -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,    75,    76,
      77,    78,    -1,    -1,    -1,    82,    83,    84,    85,    86,
      87,    88,    -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,   102,   103,   104,   105,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,   113,   114,     3,     4,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      -1,    16,    17,    18,    -1,    -1,    -1,    22,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    30,    31,    32,    33,    34,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    47,    48,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,    64,
      -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,
      75,    76,    77,    78,    -1,    -1,    -1,    82,    83,    84,
      85,    86,    87,    88,    -1,    -1,    -1,    92,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,   103,   104,
     105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,   114,
       3,     4,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,    -1,    16,    17,    18,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    30,    31,    32,
      33,    34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    47,    48,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,
      -1,    64,    -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,
      -1,    -1,    75,    76,    77,    78,    -1,    -1,    -1,    82,
      83,    84,    85,    86,    87,    88,    -1,    -1,    -1,    92,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,
     103,   104,   105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
     113,   114,     3,     4,     5,     6,     7,     8,     9,    10,
      11,    12,    13,    14,    -1,    16,    17,    18,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    30,
      31,    32,    33,    34,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    47,    48,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,
      -1,    -1,    -1,    64,    -1,    -1,    -1,    68,    -1,    -1,
      -1,    -1,    -1,    -1,    75,    76,    77,    78,    -1,    -1,
      -1,    -1,    83,    84,    85,    86,    87,    88,    89,    -1,
      -1,    92,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,   102,   103,   104,   105,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,   113,   114,     3,     4,     5,     6,     7,     8,
       9,    10,    11,    12,    13,    14,    -1,    16,    17,    18,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    30,    31,    32,    33,    34,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    47,    48,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      59,    -1,    -1,    -1,    -1,    64,    -1,    -1,    -1,    68,
      -1,    -1,    -1,    -1,    -1,    -1,    75,    76,    77,    78,
      -1,    -1,    -1,    -1,    83,    84,    85,    86,    87,    88,
      -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,   102,   103,   104,   105,    -1,    -1,   108,
      -1,    -1,    -1,    -1,   113,   114,     3,     4,     5,     6,
       7,     8,     9,    10,    11,    12,    13,    14,    -1,    16,
      17,    18,    -1,    -1,    -1,    -1,    23,    -1,    -1,    -1,
      -1,    -1,    -1,    30,    31,    32,    33,    34,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      47,    48,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    59,    -1,    -1,    -1,    -1,    64,    -1,    -1,
      -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,    75,    76,
      77,    78,    -1,    -1,    -1,    -1,    83,    84,    85,    86,
      87,    88,    -1,    -1,    -1,    92,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,   102,   103,   104,   105,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,   113,   114,     3,     4,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      -1,    16,    17,    18,    -1,    -1,    21,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    30,    31,    32,    33,    34,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    47,    48,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,    -1,    64,
      -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,    -1,    -1,
      75,    76,    77,    78,    -1,    -1,    -1,    -1,    83,    84,
      85,    86,    87,    88,    -1,    -1,    -1,    92,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,   103,   104,
     105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   113,   114,
       3,     4,     5,     6,     7,     8,     9,    10,    11,    12,
      13,    14,    -1,    16,    17,    18,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    30,    31,    32,
      33,    34,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    47,    48,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,    -1,    -1,
      -1,    64,    -1,    -1,    -1,    68,    -1,    -1,    -1,    -1,
      -1,    -1,    75,    76,    77,    78,    -1,    -1,    -1,    -1,
      83,    84,    85,    86,    87,    88,    -1,    -1,    -1,    92,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,   102,
     103,   104,   105,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
     113,   114,     3,     4,     5,     6,     7,     8,     9,    10,
      11,    12,    -1,    -1,    -1,    16,    17,    18,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      31,    32,    -1,    34,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    47,    48,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,
      -1,    -1,    -1,    64,    -1,    -1,    -1,    68,    -1,    -1,
      -1,    -1,    -1,    -1,    75,    76,    77,    78,    -1,    -1,
      -1,    -1,    83,    84,    85,    86,    87,    -1,    -1,    -1,
      -1,    92,     3,     4,     5,     6,     7,     8,     9,    10,
      11,    12,    -1,    -1,    -1,    16,    17,    18,    -1,    -1,
      -1,    -1,   113,   114,    -1,    -1,    -1,    -1,    -1,    -1,
      31,    32,    -1,    34,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    59,    -1,
      -1,    -1,    -1,    64,    -1,    -1,    -1,    68,    -1,    -1,
      -1,    -1,    -1,    -1,    75,    76,    77,    -1,    -1,    -1,
      -1,    -1,    83,    84,    85,    86,    87,    -1,    -1,    -1,
      -1,    92,    -1,    -1,    -1,    -1,    97,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,   113,   114
};

/* YYSTOS[STATE-NUM] -- The symbol kind of the accessing symbol of
   state STATE-NUM.  */
static const yytype_uint8 yystos[] =
{
       0,   121,   122,   123,     0,     3,     4,     5,     6,     7,
       8,     9,    10,    11,    12,    13,    14,    16,    17,    18,
      28,    30,    31,    32,    33,    34,    47,    48,    51,    52,
      53,    54,    55,    58,    59,    60,    61,    62,    63,    64,
      65,    68,    69,    72,    73,    74,    75,    76,    77,    78,
      82,    83,    84,    85,    86,    87,    88,    92,   102,   103,
     104,   105,   113,   114,   115,   116,   124,   125,   126,   127,
     128,   129,   138,   139,   140,   141,   142,   143,   144,   146,
      93,   114,   145,    94,   114,   113,   141,   139,   109,    25,
      26,    96,   139,   148,   113,    24,   124,   139,   149,   113,
     142,   142,   113,   131,   131,   113,   131,   113,   131,     6,
      75,    76,    77,   113,   130,    15,    98,   136,   138,    27,
      27,    27,   124,   124,   124,   124,    29,     6,     7,     8,
      97,   150,    97,   150,    97,   150,    97,   143,   138,     6,
      95,   147,   147,   147,   147,    20,   147,    89,   141,   117,
     138,   141,   141,   141,   141,    99,   118,   138,   119,   138,
     122,   115,    51,    52,    53,    54,    55,    79,    80,    81,
     108,    35,    36,    37,    38,    39,    40,    41,    42,    43,
      44,    45,    49,    50,   102,   103,   108,   110,    46,    47,
      48,    90,   114,   145,    21,   103,   138,   138,   138,   138,
     118,   138,   125,   129,   138,   139,   118,   138,   148,   139,
     108,   139,    24,   118,   138,   149,   138,   124,   124,   118,
     124,   118,   124,   113,   134,   135,   138,    97,   150,   115,
     136,   137,   124,    66,    67,    70,   124,   151,   151,   151,
     152,    22,   138,   114,   145,   113,   113,    20,   117,   114,
      99,   118,   119,   117,   138,   138,   138,   138,   138,   138,
     138,   138,   141,   141,   141,   141,   141,   141,   141,   141,
      23,   141,   141,   141,   141,   141,   141,   141,   141,   141,
     141,   141,    19,    91,   113,   114,   145,   138,   117,    21,
     117,   119,   117,   119,   118,   117,   118,   118,   138,   139,
     118,   138,   118,   108,   118,   138,   118,   132,   132,   124,
     124,   118,   138,   124,   115,   118,   151,   134,   124,   100,
     118,   138,   138,   113,   118,   150,   118,   118,   118,   143,
     117,   117,   138,   118,   138,   118,   138,   138,   114,   109,
     113,   118,   138,   138,   119,   117,   118,   118,   118,   138,
     118,    56,    57,   133,   133,   118,   135,   138,   124,   118,
     124,   101,     6,   108,   108,   119,   118,   118,   119,   138,
     141,   118,   138,   118,   119,   118,   131,   124,   115,   134,
     141,   118,   119,   118,   124,   135,   124,   124,   118,    71,
     124,   124
};

/* YYR1[RULE-NUM] -- Symbol kind of the left-hand side of rule RULE-NUM.  */
static const yytype_uint8 yyr1[] =
{
       0,   120,   121,   122,   122,   123,   123,   123,   123,   123,
     124,   125,   125,   125,   126,   126,   126,   126,   127,   127,
     127,   127,   127,   127,   128,   128,   128,   128,   128,   128,
     128,   128,   128,   128,   129,   129,   129,   129,   129,   129,
     129,   129,   129,   129,   129,   129,   129,   129,   129,   129,
     129,   129,   130,   130,   130,   131,   132,   132,   133,   133,
     134,   134,   135,   135,   136,   136,   137,   137,   137,   138,
     138,   138,   138,   138,   139,   139,   139,   139,   140,   140,
     141,   141,   141,   141,   141,   141,   141,   141,   141,   141,
     141,   141,   141,   141,   141,   141,   141,   141,   141,   141,
     141,   141,   141,   141,   141,   141,   141,   141,   141,   141,
     141,   141,   141,   141,   141,   141,   141,   141,   142,   142,
     142,   142,   142,   142,   142,   143,   143,   143,   143,   143,
     143,   143,   143,   144,   144,   144,   144,   144,   144,   144,
     144,   145,   145,   145,   146,   146,   146,   146,   146,   146,
     146,   146,   146,   146,   146,   146,   146,   146,   146,   146,
     146,   146,   146,   146,   146,   146,   146,   146,   146,   146,
     146,   146,   146,   146,   146,   146,   146,   146,   146,   146,
     146,   146,   146,   146,   146,   146,   146,   146,   146,   146,
     146,   146,   146,   146,   146,   146,   146,   146,   146,   146,
     146,   146,   147,   147,   147,   148,   148,   148,   149,   150,
     150,   150,   151,   151,   151,   152,   152,   152
};

/* YYR2[RULE-NUM] -- Number of symbols on the right-hand side of rule RULE-NUM.  */
static const yytype_int8 yyr2[] =
{
       0,     2,     1,     1,     2,     0,     2,     2,     3,     2,
       3,     1,     1,     3,     2,     1,     4,     4,     1,     3,
       3,     3,     3,     3,     1,     1,     2,     1,     2,     1,
       2,     1,     2,     2,     5,     5,     3,     4,     3,     4,
       5,     7,     4,     5,     9,     1,     3,     4,     3,     7,
       9,     3,     1,     1,     1,     3,     0,     4,     0,     2,
       2,     3,     0,     1,     0,     3,     0,     2,     4,     3,
       3,     3,     2,     1,     1,     2,     1,     2,     3,     3,
       1,     3,     2,     2,     2,     2,     2,     3,     3,     3,
       3,     3,     3,     3,     3,     3,     3,     3,     3,     3,
       3,     3,     3,     5,     3,     2,     2,     2,     2,     3,
       1,     2,     2,     3,     3,     4,     2,     3,     1,     2,
       2,     2,     2,     2,     4,     1,     1,     4,     5,     3,
       3,     5,     6,     4,     2,     5,     3,     5,     3,     4,
       2,     3,     4,     3,     1,     1,     1,     1,     1,     1,
       1,     1,     4,     4,     2,     2,     3,     3,     5,     6,
       2,     3,     2,     3,     3,     4,     1,     1,     1,     1,
       1,     2,     4,     2,     4,     2,     4,     2,     2,     2,
       2,     2,     4,     5,     2,     4,     5,     3,     2,     2,
       3,     4,     4,     5,     3,     4,     4,     5,     5,     6,
       4,     5,     1,     3,     3,     1,     1,     3,     1,     1,
       1,     1,     0,     2,     3,     0,     2,     3
};


enum { YYENOMEM = -2 };

#define yyerrok         (yyerrstatus = 0)
#define yyclearin       (yychar = YYEMPTY)

#define YYACCEPT        goto yyacceptlab
#define YYABORT         goto yyabortlab
#define YYERROR         goto yyerrorlab
#define YYNOMEM         goto yyexhaustedlab


#define YYRECOVERING()  (!!yyerrstatus)

#define YYBACKUP(Token, Value)                                    \
  do                                                              \
    if (yychar == YYEMPTY)                                        \
      {                                                           \
        yychar = (Token);                                         \
        yylval = (Value);                                         \
        YYPOPSTACK (yylen);                                       \
        yystate = *yyssp;                                         \
        goto yybackup;                                            \
      }                                                           \
    else                                                          \
      {                                                           \
        yyerror (&yylloc, p, YY_("syntax error: cannot back up")); \
        YYERROR;                                                  \
      }                                                           \
  while (0)

/* Backward compatibility with an undocumented macro.
   Use YYerror or YYUNDEF. */
#define YYERRCODE YYUNDEF

/* YYLLOC_DEFAULT -- Set CURRENT to span from RHS[1] to RHS[N].
   If N is 0, then set CURRENT to the empty location which ends
   the previous symbol: RHS[0] (always defined).  */

#ifndef YYLLOC_DEFAULT
# define YYLLOC_DEFAULT(Current, Rhs, N)                                \
    do                                                                  \
      if (N)                                                            \
        {                                                               \
          (Current).first_line   = YYRHSLOC (Rhs, 1).first_line;        \
          (Current).first_column = YYRHSLOC (Rhs, 1).first_column;      \
          (Current).last_line    = YYRHSLOC (Rhs, N).last_line;         \
          (Current).last_column  = YYRHSLOC (Rhs, N).last_column;       \
        }                                                               \
      else                                                              \
        {                                                               \
          (Current).first_line   = (Current).last_line   =              \
            YYRHSLOC (Rhs, 0).last_line;                                \
          (Current).first_column = (Current).last_column =              \
            YYRHSLOC (Rhs, 0).last_column;                              \
        }                                                               \
    while (0)
#endif

#define YYRHSLOC(Rhs, K) ((Rhs)[K])


/* Enable debugging if requested.  */
#if YYDEBUG

# ifndef YYFPRINTF
#  include <stdio.h> /* INFRINGES ON USER NAME SPACE */
#  define YYFPRINTF fprintf
# endif

# define YYDPRINTF(Args)                        \
do {                                            \
  if (yydebug)                                  \
    YYFPRINTF Args;                             \
} while (0)


/* YYLOCATION_PRINT -- Print the location on the stream.
   This macro was not mandated originally: define only if we know
   we won't break user code: when these are the locations we know.  */

# ifndef YYLOCATION_PRINT

#  if defined YY_LOCATION_PRINT

   /* Temporary convenience wrapper in case some people defined the
      undocumented and private YY_LOCATION_PRINT macros.  */
#   define YYLOCATION_PRINT(File, Loc, p)  YY_LOCATION_PRINT(File, *(Loc), p)

#  elif defined YYLTYPE_IS_TRIVIAL && YYLTYPE_IS_TRIVIAL

/* Print *YYLOCP on YYO.  Private, do not rely on its existence. */

YY_ATTRIBUTE_UNUSED
static int
yy_location_print_ (FILE *yyo, YYLTYPE const * const yylocp)
{
  int res = 0;
  int end_col = 0 != yylocp->last_column ? yylocp->last_column - 1 : 0;
  if (0 <= yylocp->first_line)
    {
      res += YYFPRINTF (yyo, "%d", yylocp->first_line);
      if (0 <= yylocp->first_column)
        res += YYFPRINTF (yyo, ".%d", yylocp->first_column);
    }
  if (0 <= yylocp->last_line)
    {
      if (yylocp->first_line < yylocp->last_line)
        {
          res += YYFPRINTF (yyo, "-%d", yylocp->last_line);
          if (0 <= end_col)
            res += YYFPRINTF (yyo, ".%d", end_col);
        }
      else if (0 <= end_col && yylocp->first_column < end_col)
        res += YYFPRINTF (yyo, "-%d", end_col);
    }
  return res;
}

#   define YYLOCATION_PRINT  yy_location_print_

    /* Temporary convenience wrapper in case some people defined the
       undocumented and private YY_LOCATION_PRINT macros.  */
#   define YY_LOCATION_PRINT(File, Loc, p)  YYLOCATION_PRINT(File, &(Loc), p)

#  else

#   define YYLOCATION_PRINT(File, Loc, p) ((void) 0)
    /* Temporary convenience wrapper in case some people defined the
       undocumented and private YY_LOCATION_PRINT macros.  */
#   define YY_LOCATION_PRINT  YYLOCATION_PRINT

#  endif
# endif /* !defined YYLOCATION_PRINT */


# define YY_SYMBOL_PRINT(Title, Kind, Value, Location, p) \
do {                                                                      \
  if (yydebug)                                                            \
    {                                                                     \
      YYFPRINTF (stderr, "%s ", Title);                                   \
      yy_symbol_print (stderr,                                            \
                  Kind, Value, Location, p);          \
      YYFPRINTF (stderr, "\n");                                           \
    }                                                                     \
} while (0)


/*-----------------------------------.
| Print this symbol's value on YYO.  |
`-----------------------------------*/

static void
yy_symbol_value_print (FILE *yyo,
                       yysymbol_kind_t yykind, YYSTYPE const * const yyvaluep, YYLTYPE const * const yylocationp, ppism_lrama_state *p)
{
  FILE *yyoutput = yyo;
  YY_USE (yyoutput);
  YY_USE (yylocationp);
  YY_USE (p);
  if (!yyvaluep)
    return;
  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
switch (yykind)
    {
      default:
        break;
    }
  YY_IGNORE_MAYBE_UNINITIALIZED_END
}


/*---------------------------.
| Print this symbol on YYO.  |
`---------------------------*/

static void
yy_symbol_print (FILE *yyo,
                 yysymbol_kind_t yykind, YYSTYPE const * const yyvaluep, YYLTYPE const * const yylocationp, ppism_lrama_state *p)
{
  YYFPRINTF (yyo, "%s %s (",
             yykind < YYNTOKENS ? "token" : "nterm", yysymbol_name (yykind));

  YYLOCATION_PRINT (yyo, yylocationp, p);
  YYFPRINTF (yyo, ": ");
  yy_symbol_value_print (yyo, yykind, yyvaluep, yylocationp, p);
  YYFPRINTF (yyo, ")");
}

/*------------------------------------------------------------------.
| yy_stack_print -- Print the state stack from its BOTTOM up to its |
| TOP (included).                                                   |
`------------------------------------------------------------------*/

static void
yy_stack_print (yy_state_t *yybottom, yy_state_t *yytop, ppism_lrama_state *p)
{
  YYFPRINTF (stderr, "Stack now");
  for (; yybottom <= yytop; yybottom++)
    {
      int yybot = *yybottom;
      YYFPRINTF (stderr, " %d", yybot);
    }
  YYFPRINTF (stderr, "\n");
}

# define YY_STACK_PRINT(Bottom, Top, p)     \
do {                                                            \
  if (yydebug)                                                  \
    yy_stack_print ((Bottom), (Top), p);    \
} while (0)


/*------------------------------------------------.
| Report that the YYRULE is going to be reduced.  |
`------------------------------------------------*/

static void
yy_reduce_print (yy_state_t *yyssp, YYSTYPE *yyvsp, YYLTYPE *yylsp,
                 int yyrule, ppism_lrama_state *p)
{
  int yylno = yyrline[yyrule];
  int yynrhs = yyr2[yyrule];
  int yyi;
  YYFPRINTF (stderr, "Reducing stack by rule %d (line %d):\n",
             yyrule - 1, yylno);
  /* The symbols being reduced.  */
  for (yyi = 0; yyi < yynrhs; yyi++)
    {
      YYFPRINTF (stderr, "   $%d = ", yyi + 1);
      yy_symbol_print (stderr,
                       YY_ACCESSING_SYMBOL (+yyssp[yyi + 1 - yynrhs]),
                       &yyvsp[(yyi + 1) - (yynrhs)],
                       &(yylsp[(yyi + 1) - (yynrhs)]), p);
      YYFPRINTF (stderr, "\n");
    }
}

# define YY_REDUCE_PRINT(Rule, p) \
do {                                    \
  if (yydebug)                          \
    yy_reduce_print (yyssp, yyvsp, yylsp, Rule, p); \
} while (0)

/* Nonzero means print parse trace.  It is left uninitialized so that
   multiple parsers can coexist.  */
#ifndef yydebug
int yydebug;
#endif
#else /* !YYDEBUG */
# define YYDPRINTF(Args) ((void) 0)
# define YY_SYMBOL_PRINT(Title, Kind, Value, Location, p)
# define YY_STACK_PRINT(Bottom, Top, p)
# define YY_REDUCE_PRINT(Rule, p)
#endif /* !YYDEBUG */


/* YYINITDEPTH -- initial size of the parser's stacks.  */
#ifndef YYINITDEPTH
# define YYINITDEPTH 200
#endif

/* YYMAXDEPTH -- maximum size the stacks can grow to (effective only
   if the built-in stack extension method is used).

   Do not make this value too large; the results are undefined if
   YYSTACK_ALLOC_MAXIMUM < YYSTACK_BYTES (YYMAXDEPTH)
   evaluated with infinite-precision integer arithmetic.  */

#ifndef YYMAXDEPTH
# define YYMAXDEPTH 10000
#endif


/* Context of a parse error.  */
typedef struct
{
  yy_state_t *yyssp;
  yysymbol_kind_t yytoken;
  YYLTYPE *yylloc;
} yypcontext_t;

/* Put in YYARG at most YYARGN of the expected tokens given the
   current YYCTX, and return the number of tokens stored in YYARG.  If
   YYARG is null, return the number of expected tokens (guaranteed to
   be less than YYNTOKENS).  Return YYENOMEM on memory exhaustion.
   Return 0 if there are more than YYARGN expected tokens, yet fill
   YYARG up to YYARGN. */
static int
yypcontext_expected_tokens (const yypcontext_t *yyctx,
                            yysymbol_kind_t yyarg[], int yyargn)
{
  /* Actual size of YYARG. */
  int yycount = 0;
  int yyn = yypact[+*yyctx->yyssp];
  if (!yypact_value_is_default (yyn))
    {
      /* Start YYX at -YYN if negative to avoid negative indexes in
         YYCHECK.  In other words, skip the first -YYN actions for
         this state because they are default actions.  */
      int yyxbegin = yyn < 0 ? -yyn : 0;
      /* Stay within bounds of both yycheck and yytname.  */
      int yychecklim = YYLAST - yyn + 1;
      int yyxend = yychecklim < YYNTOKENS ? yychecklim : YYNTOKENS;
      int yyx;
      for (yyx = yyxbegin; yyx < yyxend; ++yyx)
        if (yycheck[yyx + yyn] == yyx && yyx != YYSYMBOL_YYerror
            && !yytable_value_is_error (yytable[yyx + yyn]))
          {
            if (!yyarg)
              ++yycount;
            else if (yycount == yyargn)
              return 0;
            else
              yyarg[yycount++] = YY_CAST (yysymbol_kind_t, yyx);
          }
    }
  if (yyarg && yycount == 0 && 0 < yyargn)
    yyarg[0] = YYSYMBOL_YYEMPTY;
  return yycount;
}




#ifndef yystrlen
# if defined __GLIBC__ && defined _STRING_H
#  define yystrlen(S) (YY_CAST (YYPTRDIFF_T, strlen (S)))
# else
/* Return the length of YYSTR.  */
static YYPTRDIFF_T
yystrlen (const char *yystr)
{
  YYPTRDIFF_T yylen;
  for (yylen = 0; yystr[yylen]; yylen++)
    continue;
  return yylen;
}
# endif
#endif

#ifndef yystpcpy
# if defined __GLIBC__ && defined _STRING_H && defined _GNU_SOURCE
#  define yystpcpy stpcpy
# else
/* Copy YYSRC to YYDEST, returning the address of the terminating '\0' in
   YYDEST.  */
static char *
yystpcpy (char *yydest, const char *yysrc)
{
  char *yyd = yydest;
  const char *yys = yysrc;

  while ((*yyd++ = *yys++) != '\0')
    continue;

  return yyd - 1;
}
# endif
#endif

#ifndef yytnamerr
/* Copy to YYRES the contents of YYSTR after stripping away unnecessary
   quotes and backslashes, so that it's suitable for yyerror.  The
   heuristic is that double-quoting is unnecessary unless the string
   contains an apostrophe, a comma, or backslash (other than
   backslash-backslash).  YYSTR is taken from yytname.  If YYRES is
   null, do not copy; instead, return the length of what the result
   would have been.  */
static YYPTRDIFF_T
yytnamerr (char *yyres, const char *yystr)
{
  if (*yystr == '"')
    {
      YYPTRDIFF_T yyn = 0;
      char const *yyp = yystr;
      for (;;)
        switch (*++yyp)
          {
          case '\'':
          case ',':
            goto do_not_strip_quotes;

          case '\\':
            if (*++yyp != '\\')
              goto do_not_strip_quotes;
            else
              goto append;

          append:
          default:
            if (yyres)
              yyres[yyn] = *yyp;
            yyn++;
            break;

          case '"':
            if (yyres)
              yyres[yyn] = '\0';
            return yyn;
          }
    do_not_strip_quotes: ;
    }

  if (yyres)
    return yystpcpy (yyres, yystr) - yyres;
  else
    return yystrlen (yystr);
}
#endif


static int
yy_syntax_error_arguments (const yypcontext_t *yyctx,
                           yysymbol_kind_t yyarg[], int yyargn)
{
  /* Actual size of YYARG. */
  int yycount = 0;
  /* There are many possibilities here to consider:
     - If this state is a consistent state with a default action, then
       the only way this function was invoked is if the default action
       is an error action.  In that case, don't check for expected
       tokens because there are none.
     - The only way there can be no lookahead present (in yychar) is if
       this state is a consistent state with a default action.  Thus,
       detecting the absence of a lookahead is sufficient to determine
       that there is no unexpected or expected token to report.  In that
       case, just report a simple "syntax error".
     - Don't assume there isn't a lookahead just because this state is a
       consistent state with a default action.  There might have been a
       previous inconsistent state, consistent state with a non-default
       action, or user semantic action that manipulated yychar.
     - Of course, the expected token list depends on states to have
       correct lookahead information, and it depends on the parser not
       to perform extra reductions after fetching a lookahead from the
       scanner and before detecting a syntax error.  Thus, state merging
       (from LALR or IELR) and default reductions corrupt the expected
       token list.  However, the list is correct for canonical LR with
       one exception: it will still contain any token that will not be
       accepted due to an error action in a later state.
  */
  if (yyctx->yytoken != YYSYMBOL_YYEMPTY)
    {
      int yyn;
      if (yyarg)
        yyarg[yycount] = yyctx->yytoken;
      ++yycount;
      yyn = yypcontext_expected_tokens (yyctx,
                                        yyarg ? yyarg + 1 : yyarg, yyargn - 1);
      if (yyn == YYENOMEM)
        return YYENOMEM;
      else
        yycount += yyn;
    }
  return yycount;
}

/* Copy into *YYMSG, which is of size *YYMSG_ALLOC, an error message
   about the unexpected token YYTOKEN for the state stack whose top is
   YYSSP.

   Return 0 if *YYMSG was successfully written.  Return -1 if *YYMSG is
   not large enough to hold the message.  In that case, also set
   *YYMSG_ALLOC to the required number of bytes.  Return YYENOMEM if the
   required number of bytes is too large to store.  */
static int
yysyntax_error (YYPTRDIFF_T *yymsg_alloc, char **yymsg,
                const yypcontext_t *yyctx, ppism_lrama_state *p)
{
  enum { YYARGS_MAX = 5 };
  /* Internationalized format string. */
  const char *yyformat = YY_NULLPTR;
  /* Arguments of yyformat: reported tokens (one for the "unexpected",
     one per "expected"). */
  yysymbol_kind_t yyarg[YYARGS_MAX];
  /* Cumulated lengths of YYARG.  */
  YYPTRDIFF_T yysize = 0;

  /* Actual size of YYARG. */
  int yycount = yy_syntax_error_arguments (yyctx, yyarg, YYARGS_MAX);
  if (yycount == YYENOMEM)
    return YYENOMEM;

  switch (yycount)
    {
#define YYCASE_(N, S)                       \
      case N:                               \
        yyformat = S;                       \
        break
    default: /* Avoid compiler warnings. */
      YYCASE_(0, YY_("syntax error"));
      YYCASE_(1, YY_("syntax error, unexpected %s"));
      YYCASE_(2, YY_("syntax error, unexpected %s, expecting %s"));
      YYCASE_(3, YY_("syntax error, unexpected %s, expecting %s or %s"));
      YYCASE_(4, YY_("syntax error, unexpected %s, expecting %s or %s or %s"));
      YYCASE_(5, YY_("syntax error, unexpected %s, expecting %s or %s or %s or %s"));
#undef YYCASE_
    }

  /* Compute error message size.  Don't count the "%s"s, but reserve
     room for the terminator.  */
  yysize = yystrlen (yyformat) - 2 * yycount + 1;
  {
    int yyi;
    for (yyi = 0; yyi < yycount; ++yyi)
      {
        YYPTRDIFF_T yysize1
          = yysize + yytnamerr (YY_NULLPTR, yytname[yyarg[yyi]]);
        if (yysize <= yysize1 && yysize1 <= YYSTACK_ALLOC_MAXIMUM)
          yysize = yysize1;
        else
          return YYENOMEM;
      }
  }

  if (*yymsg_alloc < yysize)
    {
      *yymsg_alloc = 2 * yysize;
      if (! (yysize <= *yymsg_alloc
             && *yymsg_alloc <= YYSTACK_ALLOC_MAXIMUM))
        *yymsg_alloc = YYSTACK_ALLOC_MAXIMUM;
      return -1;
    }

  /* Avoid sprintf, as that infringes on the user's name space.
     Don't have undefined behavior even if the translation
     produced a string with the wrong number of "%s"s.  */
  {
    char *yyp = *yymsg;
    int yyi = 0;
    while ((*yyp = *yyformat) != '\0')
      if (*yyp == '%' && yyformat[1] == 's' && yyi < yycount)
        {
          yyp += yytnamerr (yyp, yytname[yyarg[yyi++]]);
          yyformat += 2;
        }
      else
        {
          ++yyp;
          ++yyformat;
        }
  }
  return 0;
}


/*-----------------------------------------------.
| Release the memory associated to this symbol.  |
`-----------------------------------------------*/

static void
yydestruct (const char *yymsg,
            yysymbol_kind_t yykind, YYSTYPE *yyvaluep, YYLTYPE *yylocationp, ppism_lrama_state *p)
{
  YY_USE (yyvaluep);
  YY_USE (yylocationp);
  YY_USE (p);
  if (!yymsg)
    yymsg = "Deleting";
  YY_SYMBOL_PRINT (yymsg, yykind, yyvaluep, yylocationp, p);

  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  switch (yykind)
    {
      default:
        break;
    }
  YY_IGNORE_MAYBE_UNINITIALIZED_END
}






/*----------.
| yyparse.  |
`----------*/

int
yyparse (ppism_lrama_state *p)
{
/* Lookahead token kind.  */
int yychar;


/* The semantic value of the lookahead symbol.  */
/* Default value used for initialization, for pacifying older GCCs
   or non-GCC compilers.  */
#ifdef __cplusplus
static const YYSTYPE yyval_default = {};
(void) yyval_default;
#else
YY_INITIAL_VALUE (static const YYSTYPE yyval_default;)
#endif
YYSTYPE yylval YY_INITIAL_VALUE (= yyval_default);

/* Location data for the lookahead symbol.  */
static const YYLTYPE yyloc_default
# if defined YYLTYPE_IS_TRIVIAL && YYLTYPE_IS_TRIVIAL
  = { 1, 1, 1, 1 }
# endif
;
YYLTYPE yylloc = yyloc_default;

    /* Number of syntax errors so far.  */
    int yynerrs = 0;
    YY_USE (yynerrs); /* Silence compiler warning.  */

    yy_state_fast_t yystate = 0;
    /* Number of tokens to shift before error messages enabled.  */
    int yyerrstatus = 0;

    /* Refer to the stacks through separate pointers, to allow yyoverflow
       to reallocate them elsewhere.  */

    /* Their size.  */
    YYPTRDIFF_T yystacksize = YYINITDEPTH;

    /* The state stack: array, bottom, top.  */
    yy_state_t yyssa[YYINITDEPTH];
    yy_state_t *yyss = yyssa;
    yy_state_t *yyssp = yyss;

    /* The semantic value stack: array, bottom, top.  */
    YYSTYPE yyvsa[YYINITDEPTH];
    YYSTYPE *yyvs = yyvsa;
    YYSTYPE *yyvsp = yyvs;

    /* The location stack: array, bottom, top.  */
    YYLTYPE yylsa[YYINITDEPTH];
    YYLTYPE *yyls = yylsa;
    YYLTYPE *yylsp = yyls;

  int yyn;
  /* The return value of yyparse.  */
  int yyresult;
  /* Lookahead symbol kind.  */
  yysymbol_kind_t yytoken = YYSYMBOL_YYEMPTY;
  /* The variables used to return semantic value and location from the
     action routines.  */
  YYSTYPE yyval;
  YYLTYPE yyloc;

  /* The locations where the error started and ended.  */
  YYLTYPE yyerror_range[3];

  /* Buffer for error messages, and its allocated size.  */
  char yymsgbuf[128];
  char *yymsg = yymsgbuf;
  YYPTRDIFF_T yymsg_alloc = sizeof yymsgbuf;

#define YYPOPSTACK(N)   (yyvsp -= (N), yyssp -= (N), yylsp -= (N))

  /* The number of symbols on the RHS of the reduced rule.
     Keep to zero when no symbol should be popped.  */
  int yylen = 0;

  YYDPRINTF ((stderr, "Starting parse\n"));

  yychar = YYEMPTY; /* Cause a token to be read.  */



#line 2614 "picoruby-ppism/src/perl_lrama.c"

  yylsp[0] = yylloc;
  goto yysetstate;


/*------------------------------------------------------------.
| yynewstate -- push a new state, which is found in yystate.  |
`------------------------------------------------------------*/
yynewstate:
  /* In all cases, when you get here, the value and location stacks
     have just been pushed.  So pushing a state here evens the stacks.  */
  yyssp++;


/*--------------------------------------------------------------------.
| yysetstate -- set current state (the top of the stack) to yystate.  |
`--------------------------------------------------------------------*/
yysetstate:
  YYDPRINTF ((stderr, "Entering state %d\n", yystate));
  YY_ASSERT (0 <= yystate && yystate < YYNSTATES);
  YY_IGNORE_USELESS_CAST_BEGIN
  *yyssp = YY_CAST (yy_state_t, yystate);
  YY_IGNORE_USELESS_CAST_END
  YY_STACK_PRINT (yyss, yyssp, p);

  if (yyss + yystacksize - 1 <= yyssp)
#if !defined yyoverflow && !defined YYSTACK_RELOCATE
    YYNOMEM;
#else
    {
      /* Get the current used size of the three stacks, in elements.  */
      YYPTRDIFF_T yysize = yyssp - yyss + 1;

# if defined yyoverflow
      {
        /* Give user a chance to reallocate the stack.  Use copies of
           these so that the &'s don't force the real ones into
           memory.  */
        yy_state_t *yyss1 = yyss;
        YYSTYPE *yyvs1 = yyvs;
        YYLTYPE *yyls1 = yyls;

        /* Each stack pointer address is followed by the size of the
           data in use in that stack, in bytes.  This used to be a
           conditional around just the two extra args, but that might
           be undefined if yyoverflow is a macro.  */
        yyoverflow (YY_("memory exhausted"),
                    &yyss1, yysize * YYSIZEOF (*yyssp),
                    &yyvs1, yysize * YYSIZEOF (*yyvsp),
                    &yyls1, yysize * YYSIZEOF (*yylsp),
                    &yystacksize);
        yyss = yyss1;
        yyvs = yyvs1;
        yyls = yyls1;
      }
# else /* defined YYSTACK_RELOCATE */
      /* Extend the stack our own way.  */
      if (YYMAXDEPTH <= yystacksize)
        YYNOMEM;
      yystacksize *= 2;
      if (YYMAXDEPTH < yystacksize)
        yystacksize = YYMAXDEPTH;

      {
        yy_state_t *yyss1 = yyss;
        union yyalloc *yyptr =
          YY_CAST (union yyalloc *,
                   YYSTACK_ALLOC (YY_CAST (YYSIZE_T, YYSTACK_BYTES (yystacksize))));
        if (! yyptr)
          YYNOMEM;
        YYSTACK_RELOCATE (yyss_alloc, yyss);
        YYSTACK_RELOCATE (yyvs_alloc, yyvs);
        YYSTACK_RELOCATE (yyls_alloc, yyls);
#  undef YYSTACK_RELOCATE
        if (yyss1 != yyssa)
          YYSTACK_FREE (yyss1);
      }
# endif

      yyssp = yyss + yysize - 1;
      yyvsp = yyvs + yysize - 1;
      yylsp = yyls + yysize - 1;

      YY_IGNORE_USELESS_CAST_BEGIN
      YYDPRINTF ((stderr, "Stack size increased to %ld\n",
                  YY_CAST (long, yystacksize)));
      YY_IGNORE_USELESS_CAST_END

      if (yyss + yystacksize - 1 <= yyssp)
        YYABORT;
    }
#endif /* !defined yyoverflow && !defined YYSTACK_RELOCATE */


  if (yystate == YYFINAL)
    YYACCEPT;

  goto yybackup;


/*-----------.
| yybackup.  |
`-----------*/
yybackup:
  /* Do appropriate processing given the current state.  Read a
     lookahead token if we need one and don't already have one.  */

  /* First try to decide what to do without reference to lookahead token.  */
  yyn = yypact[yystate];
  if (yypact_value_is_default (yyn))
    goto yydefault;

  /* Not known => get a lookahead token if don't already have one.  */

  /* YYCHAR is either empty, or end-of-input, or a valid lookahead.  */
  if (yychar == YYEMPTY)
    {
      YYDPRINTF ((stderr, "Reading a token\n"));
      yychar = yylex (&yylval, &yylloc, p);
    }

  if (yychar <= YYEOF)
    {
      yychar = YYEOF;
      yytoken = YYSYMBOL_YYEOF;
      YYDPRINTF ((stderr, "Now at end of input.\n"));
    }
  else if (yychar == YYerror)
    {
      /* The scanner already issued an error message, process directly
         to error recovery.  But do not keep the error token as
         lookahead, it is too special and may lead us to an endless
         loop in error recovery. */
      yychar = YYUNDEF;
      yytoken = YYSYMBOL_YYerror;
      yyerror_range[1] = yylloc;
      goto yyerrlab1;
    }
  else
    {
      yytoken = YYTRANSLATE (yychar);
      YY_SYMBOL_PRINT ("Next token is", yytoken, &yylval, &yylloc, p);
    }

  /* If the proper action on seeing token YYTOKEN is to reduce or to
     detect an error, take that action.  */
  yyn += yytoken;
  if (yyn < 0 || YYLAST < yyn || yycheck[yyn] != yytoken)
    goto yydefault;
  yyn = yytable[yyn];
  if (yyn <= 0)
    {
      if (yytable_value_is_error (yyn))
        goto yyerrlab;
      yyn = -yyn;
      goto yyreduce;
    }

  /* Count tokens shifted since error; after three, turn off error
     status.  */
  if (yyerrstatus)
    yyerrstatus--;

  /* Shift the lookahead token.  */
  YY_SYMBOL_PRINT ("Shifting", yytoken, &yylval, &yylloc, p);
  yystate = yyn;
  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  *++yyvsp = yylval;
  YY_IGNORE_MAYBE_UNINITIALIZED_END
  *++yylsp = yylloc;


  /* Discard the shifted token.  */
  yychar = YYEMPTY;
  goto yynewstate;


/*-----------------------------------------------------------.
| yydefault -- do the default action for the current state.  |
`-----------------------------------------------------------*/
yydefault:
  yyn = yydefact[yystate];
  if (yyn == 0)
    goto yyerrlab;
  goto yyreduce;


/*-----------------------------.
| yyreduce -- do a reduction.  |
`-----------------------------*/
yyreduce:
  /* yyn is the number of a rule to reduce with.  */
  yylen = yyr2[yyn];

  /* If YYLEN is nonzero, implement the default value of the action:
     '$$ = $1'.

     Otherwise, the following line sets YYVAL to garbage.
     This behavior is undocumented and Bison
     users should not rely upon it.  Assigning to YYVAL
     unconditionally makes the parser a bit smaller, and it avoids a
     GCC warning that YYVAL may be used uninitialized.  */
  yyval = yyvsp[1-yylen];


  /* Default location. */
  YYLLOC_DEFAULT (yyloc, (yylsp - yylen), yylen);
  yyerror_range[1] = yyloc;
  YY_REDUCE_PRINT (yyn, p);
  switch (yyn)
    {
  case 2: /* program: body  */
#line 147 "picoruby-ppism/src/perl_lrama.y"
         { p->result = nd(p, 1, "block", 1, (yyvsp[0].node)); }
#line 2829 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 4: /* body: stmts lsimple  */
#line 153 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2835 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 5: /* stmts: %empty  */
#line 157 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 2841 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 7: /* stmts: stmts compound  */
#line 159 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = mrb_nil_p((yyvsp[0].node)) ? (yyvsp[-1].node) : push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2847 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 8: /* stmts: stmts lsimple ';'  */
#line 160 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[-1].node)); }
#line 2853 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 9: /* stmts: stmts USE_PARENT  */
#line 161 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2859 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 10: /* block: '{' body '}'  */
#line 165 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-2]).first_line, "block", 1, (yyvsp[-1].node)); }
#line 2865 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 13: /* lsimple: LABEL ':' lsimple  */
#line 172 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = nd(p, (yylsp[-2]).first_line, "label", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2871 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 14: /* nomod: PACKAGE PKG_NAME  */
#line 177 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-1]).first_line, "package", 1, (yyvsp[0].node)); }
#line 2877 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 15: /* nomod: YADA  */
#line 178 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "yada", 0); }
#line 2883 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 16: /* nomod: DO_STMT block DOWHILE lowexpr  */
#line 179 "picoruby-ppism/src/perl_lrama.y"
                                  { (yyval.node) = nd(p, (yylsp[-3]).first_line, "do_while", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2889 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 17: /* nomod: DO_STMT block DOUNTIL lowexpr  */
#line 181 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "do_while", 2, (yyvsp[-2].node), nd(p, (yylsp[-3]).first_line, "not", 1, (yyvsp[0].node)));
      }
#line 2897 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 19: /* simple: simple IF lowexpr  */
#line 188 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = modifier(p, "if", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 2903 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 20: /* simple: simple UNLESS lowexpr  */
#line 189 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = modifier(p, "unless", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 2909 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 21: /* simple: simple WHILE lowexpr  */
#line 190 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = modifier(p, "while", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 2915 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 22: /* simple: simple UNTIL lowexpr  */
#line 191 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = modifier(p, "until", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 2921 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 23: /* simple: simple FOR lowexpr  */
#line 192 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = modifier(p, "for", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 2927 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 25: /* base: RETURN  */
#line 197 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "return", 1, mrb_nil_value()); }
#line 2933 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 26: /* base: RETURN lowexpr  */
#line 198 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "return", 1, (yyvsp[0].node)); }
#line 2939 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 27: /* base: LAST  */
#line 199 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "last", 0); }
#line 2945 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 28: /* base: LAST LOOPLABEL  */
#line 200 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "last", 1, (yyvsp[0].node)); }
#line 2951 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 29: /* base: NEXT  */
#line 201 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "next", 0); }
#line 2957 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 30: /* base: NEXT LOOPLABEL  */
#line 202 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "next", 1, (yyvsp[0].node)); }
#line 2963 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 31: /* base: REDO  */
#line 203 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "redo", 0); }
#line 2969 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 32: /* base: REDO LOOPLABEL  */
#line 204 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "redo", 1, (yyvsp[0].node)); }
#line 2975 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 33: /* base: DO_STMT block  */
#line 206 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = nd(p, (yylsp[-1]).first_line, "do_block", 1, (yyvsp[0].node)); }
#line 2981 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 34: /* compound: IF cond block elsifs else_opt  */
#line 211 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value clauses = one(p, pair(p, (yyvsp[-3].node), (yyvsp[-2].node)));
        mrb_ary_concat(p->mrb, clauses, (yyvsp[-1].node));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "if", 2, clauses, (yyvsp[0].node));
      }
#line 2991 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 35: /* compound: UNLESS cond block elsifs else_opt  */
#line 217 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value c = nd(p, (yylsp[-4]).first_line, "not", 1, (yyvsp[-3].node));
        mrb_value clauses = one(p, pair(p, c, (yyvsp[-2].node)));
        mrb_ary_concat(p->mrb, clauses, (yyvsp[-1].node));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "if", 2, clauses, (yyvsp[0].node));
      }
#line 3002 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 36: /* compound: WHILE cond block  */
#line 223 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-2]).first_line, "while", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3008 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 37: /* compound: WHILE '(' ')' block  */
#line 225 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "while", 2, nd(p, (yylsp[-3]).first_line, "num", 1, mrb_int_value(p->mrb, 1)), (yyvsp[0].node));
      }
#line 3016 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 38: /* compound: UNTIL cond block  */
#line 229 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-2]).first_line, "while", 2, nd(p, (yylsp[-2]).first_line, "not", 1, (yyvsp[-1].node)), (yyvsp[0].node));
      }
#line 3024 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 39: /* compound: UNTIL '(' ')' block  */
#line 233 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value one_v = nd(p, (yylsp[-3]).first_line, "num", 1, mrb_int_value(p->mrb, 1));
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "while", 2, nd(p, (yylsp[-3]).first_line, "not", 1, one_v), (yyvsp[0].node));
      }
#line 3033 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 40: /* compound: FOR decl_kw myvar foreach_list block  */
#line 238 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value var = nd(p, (yylsp[-4]).first_line, "my", 1, one(p, (yyvsp[-2].node)));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "foreach", 3, var, (yyvsp[-1].node), (yyvsp[0].node));
      }
#line 3042 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 41: /* compound: FOR decl_kw DECL_LPAREN myvars ')' foreach_list block  */
#line 243 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value var = nd(p, (yylsp[-4]).first_line, "mylist", 1, (yyvsp[-3].node));
        (yyval.node) = nd(p, (yylsp[-6]).first_line, "foreach", 3, var, (yyvsp[-1].node), (yyvsp[0].node));
      }
#line 3051 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 42: /* compound: FOR SCALAR foreach_list block  */
#line 248 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "foreach", 3, nd(p, (yylsp[-2]).first_line, "sv", 1, (yyvsp[-2].node)), (yyvsp[-1].node), (yyvsp[0].node));
      }
#line 3059 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 43: /* compound: FOR '(' lowexpr ')' block  */
#line 252 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value var = nd(p, (yylsp[-4]).first_line, "sv", 1, str(p, "_"));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "foreach", 3, var, as_list(p, (yyvsp[-2].node), (yylsp[-4]).first_line), (yyvsp[0].node));
      }
#line 3068 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 44: /* compound: FOR '(' opt_expr ';' opt_expr ';' opt_expr ')' block  */
#line 257 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-8]).first_line, "cfor", 4, (yyvsp[-6].node), (yyvsp[-4].node), (yyvsp[-2].node), (yyvsp[0].node));
      }
#line 3076 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 45: /* compound: block  */
#line 260 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "bare_block", 1, (yyvsp[0].node)); }
#line 3082 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 46: /* compound: SUBDEF NAME ';'  */
#line 262 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = mrb_nil_value(); }
#line 3088 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 47: /* compound: SUBDEF NAME sig_opt block  */
#line 264 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "sub", 2, (yyvsp[-2].node), sub_body(p, (yyvsp[-1].node), (yyvsp[0].node), (yylsp[-3]).first_line));
      }
#line 3096 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 48: /* compound: PACKAGE PKG_NAME block  */
#line 267 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-2]).first_line, "package_block", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3102 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 49: /* compound: TRY block CATCH '(' SCALAR ')' block  */
#line 269 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-6]).first_line, "try", 3, (yyvsp[-5].node), nd(p, (yylsp[-2]).first_line, "sv", 1, (yyvsp[-2].node)), (yyvsp[0].node));
      }
#line 3110 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 50: /* compound: TRY block CATCH '(' SCALAR ')' block FINALLY block  */
#line 273 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-8]).first_line, "try", 4, (yyvsp[-7].node), nd(p, (yylsp[-4]).first_line, "sv", 1, (yyvsp[-4].node)), (yyvsp[-2].node), (yyvsp[0].node));
      }
#line 3118 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 51: /* compound: LABEL ':' compound  */
#line 276 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = nd(p, (yylsp[-2]).first_line, "label", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3124 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 55: /* cond: '(' lowexpr ')'  */
#line 287 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = (yyvsp[-1].node); }
#line 3130 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 56: /* elsifs: %empty  */
#line 291 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 3136 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 57: /* elsifs: elsifs ELSIF cond block  */
#line 292 "picoruby-ppism/src/perl_lrama.y"
                            { (yyval.node) = push(p, (yyvsp[-3].node), pair(p, (yyvsp[-1].node), (yyvsp[0].node))); }
#line 3142 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 58: /* else_opt: %empty  */
#line 296 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = mrb_nil_value(); }
#line 3148 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 59: /* else_opt: ELSE block  */
#line 297 "picoruby-ppism/src/perl_lrama.y"
               { (yyval.node) = (yyvsp[0].node); }
#line 3154 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 60: /* foreach_list: '(' ')'  */
#line 301 "picoruby-ppism/src/perl_lrama.y"
            { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, ary(p)); }
#line 3160 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 61: /* foreach_list: '(' lowexpr ')'  */
#line 302 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = as_list(p, (yyvsp[-1].node), (yylsp[-2]).first_line); }
#line 3166 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 62: /* opt_expr: %empty  */
#line 306 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = mrb_nil_value(); }
#line 3172 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 64: /* sig_opt: %empty  */
#line 313 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = mrb_nil_value(); }
#line 3178 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 65: /* sig_opt: SIG_LPAREN sigparams ')'  */
#line 314 "picoruby-ppism/src/perl_lrama.y"
                             { (yyval.node) = (yyvsp[-1].node); }
#line 3184 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 66: /* sigparams: %empty  */
#line 318 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 3190 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 67: /* sigparams: sigparams SIGVAR  */
#line 319 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = push(p, (yyvsp[-1].node), pair(p, (yyvsp[0].node), mrb_nil_value())); }
#line 3196 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 68: /* sigparams: sigparams SIGVAR SIGDEF expr  */
#line 320 "picoruby-ppism/src/perl_lrama.y"
                                 { (yyval.node) = push(p, (yyvsp[-3].node), pair(p, (yyvsp[-2].node), (yyvsp[0].node))); }
#line 3202 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 69: /* lowexpr: lowexpr OR lowexpr  */
#line 326 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = nd(p, (yylsp[0]).first_line, "or", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3208 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 70: /* lowexpr: lowexpr XOR lowexpr  */
#line 327 "picoruby-ppism/src/perl_lrama.y"
                        { (yyval.node) = nd(p, (yylsp[0]).first_line, "binop", 3, str(p, "xor"), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3214 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 71: /* lowexpr: lowexpr AND lowexpr  */
#line 328 "picoruby-ppism/src/perl_lrama.y"
                        { (yyval.node) = nd(p, (yylsp[0]).first_line, "and", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3220 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 72: /* lowexpr: NOT lowexpr  */
#line 329 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = nd(p, (yylsp[-1]).first_line, "not", 1, (yyvsp[0].node)); }
#line 3226 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 75: /* comma: expr ','  */
#line 337 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, one(p, (yyvsp[-1].node))); }
#line 3232 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 76: /* comma: items  */
#line 338 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = nd(p, (yylsp[0]).first_line, "list", 1, (yyvsp[0].node)); }
#line 3238 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 77: /* comma: items ','  */
#line 339 "picoruby-ppism/src/perl_lrama.y"
              { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, (yyvsp[-1].node)); }
#line 3244 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 78: /* items: expr ',' expr  */
#line 343 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = push(p, one(p, (yyvsp[-2].node)), (yyvsp[0].node)); }
#line 3250 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 79: /* items: items ',' expr  */
#line 344 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3256 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 81: /* expr: term POW expr  */
#line 349 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = nd(p, (yylsp[-2]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3262 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 82: /* expr: '!' expr  */
#line 350 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[-1]).first_line, "not", 1, (yyvsp[0].node)); }
#line 3268 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 83: /* expr: '~' expr  */
#line 351 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3274 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 84: /* expr: '-' expr  */
#line 352 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3280 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 85: /* expr: '+' expr  */
#line 353 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = (yyvsp[0].node); }
#line 3286 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 86: /* expr: REF expr  */
#line 354 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[-1]).first_line, "ref", 1, (yyvsp[0].node)); }
#line 3292 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 87: /* expr: REF REFAMP AMPNAME  */
#line 356 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-2]).first_line, "ref", 1, nd(p, (yylsp[-2]).first_line, "funcref", 1, (yyvsp[0].node)));
      }
#line 3300 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 88: /* expr: expr BIND expr  */
#line 359 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "bind", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3306 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 89: /* expr: expr MULOP expr  */
#line 360 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3312 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 90: /* expr: expr '+' expr  */
#line 361 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3318 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 91: /* expr: expr '-' expr  */
#line 362 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3324 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 92: /* expr: expr CONCAT expr  */
#line 363 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3330 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 93: /* expr: expr SHIFTOP expr  */
#line 364 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3336 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 94: /* expr: expr RELOP expr  */
#line 365 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3342 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 95: /* expr: expr ISA expr  */
#line 366 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3348 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 96: /* expr: expr ISA ISACLASS  */
#line 367 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), nd(p, (yylsp[-1]).first_line, "str", 1, (yyvsp[0].node)), (yylsp[-1]).first_line); }
#line 3354 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 97: /* expr: expr EQOP expr  */
#line 368 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3360 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 98: /* expr: expr BITAND expr  */
#line 369 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3366 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 99: /* expr: expr BITOR expr  */
#line 370 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = binop(p, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3372 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 100: /* expr: expr ANDAND expr  */
#line 371 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-1]).first_line, "and", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3378 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 101: /* expr: expr OROR expr  */
#line 373 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-1]).first_line, RSTRING_LEN((yyvsp[-1].node)) == 2 && RSTRING_PTR((yyvsp[-1].node))[0] == '/' ? "or_d" : "or", 2, (yyvsp[-2].node), (yyvsp[0].node));
      }
#line 3386 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 102: /* expr: expr DOTDOT expr  */
#line 376 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-2]).first_line, "range", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3392 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 103: /* expr: expr '?' expr ':' expr  */
#line 377 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-4]).first_line, "cond", 3, (yyvsp[-4].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3398 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 104: /* expr: expr ASSIGN expr  */
#line 378 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-2]).first_line, "assign", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3404 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 105: /* expr: LISTOP comma  */
#line 383 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-1]).first_line, "call", 2, (yyvsp[-1].node), list_items(p, (yyvsp[0].node))); }
#line 3410 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 106: /* expr: UNIOP expr  */
#line 384 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-1]).first_line, "call", 2, (yyvsp[-1].node), one(p, (yyvsp[0].node))); }
#line 3416 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 107: /* expr: PRINT comma  */
#line 385 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = print_call(p, (yyvsp[-1].node), mrb_nil_value(), list_items(p, (yyvsp[0].node)), (yylsp[-1]).first_line); }
#line 3422 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 108: /* expr: PRINT fh  */
#line 386 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = print_call(p, (yyvsp[-1].node), (yyvsp[0].node), ary(p), (yylsp[-1]).first_line); }
#line 3428 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 109: /* expr: PRINT fh comma  */
#line 387 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = print_call(p, (yyvsp[-2].node), (yyvsp[-1].node), list_items(p, (yyvsp[0].node)), (yylsp[-2]).first_line); }
#line 3434 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 110: /* expr: BLOCKOP  */
#line 388 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = block_op(p, (yyvsp[0].node), mrb_nil_value(), ary(p), (yylsp[0]).first_line); }
#line 3440 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 111: /* expr: BLOCKOP comma  */
#line 389 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = block_op(p, (yyvsp[-1].node), mrb_nil_value(), list_items(p, (yyvsp[0].node)), (yylsp[-1]).first_line); }
#line 3446 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 112: /* expr: BLOCKOP bfn  */
#line 390 "picoruby-ppism/src/perl_lrama.y"
                             { (yyval.node) = block_op(p, (yyvsp[-1].node), (yyvsp[0].node), ary(p), (yylsp[-1]).first_line); }
#line 3452 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 113: /* expr: BLOCKOP bfn comma  */
#line 391 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = block_op(p, (yyvsp[-2].node), (yyvsp[-1].node), list_items(p, (yyvsp[0].node)), (yylsp[-2]).first_line); }
#line 3458 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 114: /* expr: BLOCKOP bfn ','  */
#line 392 "picoruby-ppism/src/perl_lrama.y"
                                 { (yyval.node) = block_op(p, (yyvsp[-2].node), (yyvsp[-1].node), ary(p), (yylsp[-2]).first_line); }
#line 3464 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 115: /* expr: BLOCKOP bfn ',' comma  */
#line 393 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = block_op(p, (yyvsp[-3].node), (yyvsp[-2].node), list_items(p, (yyvsp[0].node)), (yylsp[-3]).first_line); }
#line 3470 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 116: /* expr: BLOCKOP SORTNAME  */
#line 395 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = block_op(p, (yyvsp[-1].node), nd(p, (yylsp[-1]).first_line, "funcref", 1, (yyvsp[0].node)), ary(p), (yylsp[-1]).first_line);
      }
#line 3478 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 117: /* expr: BLOCKOP SORTNAME comma  */
#line 399 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = block_op(p, (yyvsp[-2].node), nd(p, (yylsp[-2]).first_line, "funcref", 1, (yyvsp[-1].node)), list_items(p, (yyvsp[0].node)), (yylsp[-2]).first_line);
      }
#line 3486 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 119: /* term: post INC  */
#line 408 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "postfix", 2, (yyvsp[0].node), (yyvsp[-1].node)); }
#line 3492 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 120: /* term: post DEC  */
#line 409 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "postfix", 2, (yyvsp[0].node), (yyvsp[-1].node)); }
#line 3498 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 121: /* term: INC term  */
#line 410 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3504 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 122: /* term: DEC term  */
#line 411 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3510 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 123: /* term: LOCAL post  */
#line 412 "picoruby-ppism/src/perl_lrama.y"
               { (yyval.node) = nd(p, (yylsp[0]).first_line, "local", 1, one(p, (yyvsp[0].node))); }
#line 3516 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 124: /* term: LOCAL DECL_LPAREN localvars ')'  */
#line 413 "picoruby-ppism/src/perl_lrama.y"
                                    { (yyval.node) = nd(p, (yylsp[-2]).first_line, "local", 1, (yyvsp[-1].node)); }
#line 3522 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 127: /* post: post ARROW '(' ')'  */
#line 420 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = nd(p, (yylsp[-2]).first_line, "call_ref", 2, (yyvsp[-3].node), ary(p)); }
#line 3528 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 128: /* post: post ARROW '(' lowexpr ')'  */
#line 421 "picoruby-ppism/src/perl_lrama.y"
                               { (yyval.node) = nd(p, (yylsp[-3]).first_line, "call_ref", 2, (yyvsp[-4].node), list_items(p, (yyvsp[-1].node))); }
#line 3534 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 129: /* post: post ARROW DEREF_STAR  */
#line 423 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-1]).first_line, "deref", 2, keep(p, mrb_str_substr(p->mrb, (yyvsp[0].node), 0, 1)), (yyvsp[-2].node));
      }
#line 3542 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 130: /* post: post ARROW METHNAME  */
#line 426 "picoruby-ppism/src/perl_lrama.y"
                                       { (yyval.node) = nd(p, (yylsp[-1]).first_line, "method", 3, (yyvsp[-2].node), (yyvsp[0].node), ary(p)); }
#line 3548 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 131: /* post: post ARROW METHNAME '(' ')'  */
#line 427 "picoruby-ppism/src/perl_lrama.y"
                                { (yyval.node) = nd(p, (yylsp[-3]).first_line, "method", 3, (yyvsp[-4].node), (yyvsp[-2].node), ary(p)); }
#line 3554 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 132: /* post: post ARROW METHNAME '(' lowexpr ')'  */
#line 429 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "method", 3, (yyvsp[-5].node), (yyvsp[-3].node), list_items(p, (yyvsp[-1].node)));
      }
#line 3562 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 133: /* subs: SCALAR '[' lowexpr ']'  */
#line 437 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-3]).first_line, "elem", 2, (yyvsp[-3].node), (yyvsp[-1].node)); }
#line 3568 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 134: /* subs: SCALAR hsub  */
#line 438 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = nd(p, (yylsp[-1]).first_line, "helem", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3574 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 135: /* subs: SIGIL_S deref_target '[' lowexpr ']'  */
#line 439 "picoruby-ppism/src/perl_lrama.y"
                                         { (yyval.node) = nd(p, (yylsp[-4]).first_line, "index", 2, (yyvsp[-3].node), (yyvsp[-1].node)); }
#line 3580 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 136: /* subs: SIGIL_S deref_target hsub  */
#line 440 "picoruby-ppism/src/perl_lrama.y"
                              { (yyval.node) = nd(p, (yylsp[-2]).first_line, "hindex", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3586 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 137: /* subs: post ARROW '[' lowexpr ']'  */
#line 441 "picoruby-ppism/src/perl_lrama.y"
                               { (yyval.node) = nd(p, (yylsp[-3]).first_line, "index", 2, (yyvsp[-4].node), (yyvsp[-1].node)); }
#line 3592 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 138: /* subs: post ARROW hsub  */
#line 442 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = nd(p, (yylsp[-1]).first_line, "hindex", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 3598 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 139: /* subs: subs '[' lowexpr ']'  */
#line 443 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = nd(p, (yylsp[-2]).first_line, "index", 2, (yyvsp[-3].node), (yyvsp[-1].node)); }
#line 3604 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 140: /* subs: subs hsub  */
#line 444 "picoruby-ppism/src/perl_lrama.y"
              { (yyval.node) = nd(p, (yylsp[0]).first_line, "hindex", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 3610 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 141: /* hsub: SUB_LBRACE BAREKEY '}'  */
#line 449 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-2]).first_line, "str", 1, (yyvsp[-1].node)); }
#line 3616 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 142: /* hsub: SUB_LBRACE '-' BAREKEY '}'  */
#line 451 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value s = keep(p, mrb_str_new_lit(p->mrb, "-"));
        mrb_str_concat(p->mrb, s, (yyvsp[-1].node));
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "str", 1, s);
      }
#line 3626 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 143: /* hsub: SUB_LBRACE lowexpr '}'  */
#line 456 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = (yyvsp[-1].node); }
#line 3632 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 144: /* primary: NUM  */
#line 460 "picoruby-ppism/src/perl_lrama.y"
        { (yyval.node) = nd(p, (yylsp[0]).first_line, "num", 1, (yyvsp[0].node)); }
#line 3638 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 145: /* primary: STR  */
#line 461 "picoruby-ppism/src/perl_lrama.y"
        { (yyval.node) = nd(p, (yylsp[0]).first_line, "str", 1, (yyvsp[0].node)); }
#line 3644 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 147: /* primary: SCALAR  */
#line 463 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[0]).first_line, "sv", 1, (yyvsp[0].node)); }
#line 3650 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 148: /* primary: ARRAY  */
#line 464 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = nd(p, (yylsp[0]).first_line, "av", 1, (yyvsp[0].node)); }
#line 3656 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 149: /* primary: HASH  */
#line 465 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "hv", 1, (yyvsp[0].node)); }
#line 3662 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 150: /* primary: ARYLEN  */
#line 466 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "arylen", 1, (yyvsp[0].node)); }
#line 3668 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 151: /* primary: QW  */
#line 467 "picoruby-ppism/src/perl_lrama.y"
       { (yyval.node) = qw_list(p, (yyvsp[0].node), (yylsp[0]).first_line); }
#line 3674 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 152: /* primary: ARRAY '[' lowexpr ']'  */
#line 469 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "slice", 2, (yyvsp[-3].node), index_list(p, (yyvsp[-1].node), (yylsp[-3]).first_line));
      }
#line 3682 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 153: /* primary: ARRAY SLICE_LBRACE lowexpr '}'  */
#line 473 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "hslice", 2, (yyvsp[-3].node), index_list(p, (yyvsp[-1].node), (yylsp[-3]).first_line));
      }
#line 3690 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 154: /* primary: '(' ')'  */
#line 476 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, ary(p)); }
#line 3696 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 155: /* primary: '(' RPAREN_X  */
#line 477 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, ary(p)); }
#line 3702 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 156: /* primary: '(' lowexpr ')'  */
#line 478 "picoruby-ppism/src/perl_lrama.y"
                                   { (yyval.node) = paren(p, (yyvsp[-1].node), FALSE, (yylsp[-2]).first_line); }
#line 3708 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 157: /* primary: '(' lowexpr RPAREN_X  */
#line 479 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = paren(p, (yyvsp[-1].node), TRUE, (yylsp[-2]).first_line); }
#line 3714 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 158: /* primary: '(' ')' '[' lowexpr ']'  */
#line 481 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value l = nd(p, (yylsp[-4]).first_line, "list", 1, ary(p));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "lslice", 2, l, index_list(p, (yyvsp[-1].node), (yylsp[-4]).first_line));
      }
#line 3723 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 159: /* primary: '(' lowexpr ')' '[' lowexpr ']'  */
#line 486 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-5]).first_line, "lslice", 2, index_list(p, (yyvsp[-4].node), (yylsp[-5]).first_line),
                index_list(p, (yyvsp[-1].node), (yylsp[-5]).first_line));
      }
#line 3732 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 160: /* primary: '[' ']'  */
#line 490 "picoruby-ppism/src/perl_lrama.y"
            { (yyval.node) = nd(p, (yylsp[-1]).first_line, "anon_array", 1, ary(p)); }
#line 3738 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 161: /* primary: '[' lowexpr ']'  */
#line 491 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = nd(p, (yylsp[-2]).first_line, "anon_array", 1, list_items(p, (yyvsp[-1].node))); }
#line 3744 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 162: /* primary: ANON_LBRACE '}'  */
#line 492 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = nd(p, (yylsp[-1]).first_line, "anon_hash", 1, ary(p)); }
#line 3750 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 163: /* primary: ANON_LBRACE lowexpr '}'  */
#line 493 "picoruby-ppism/src/perl_lrama.y"
                            { (yyval.node) = nd(p, (yylsp[-2]).first_line, "anon_hash", 1, list_items(p, (yyvsp[-1].node))); }
#line 3756 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 164: /* primary: FUNC '(' ')'  */
#line 494 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-2]).first_line, "call", 2, (yyvsp[-2].node), ary(p)); }
#line 3762 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 165: /* primary: FUNC '(' lowexpr ')'  */
#line 495 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = nd(p, (yylsp[-3]).first_line, "call", 2, (yyvsp[-3].node), list_items(p, (yyvsp[-1].node))); }
#line 3768 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 166: /* primary: WORD0  */
#line 496 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "call", 2, (yyvsp[0].node), ary(p)); }
#line 3774 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 167: /* primary: PRINT0  */
#line 497 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = print_call(p, (yyvsp[0].node), mrb_nil_value(), ary(p), (yylsp[0]).first_line); }
#line 3780 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 168: /* primary: FATWORD  */
#line 498 "picoruby-ppism/src/perl_lrama.y"
            { (yyval.node) = nd(p, (yylsp[0]).first_line, "str", 1, (yyvsp[0].node)); }
#line 3786 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 169: /* primary: CLASSWORD  */
#line 499 "picoruby-ppism/src/perl_lrama.y"
              { (yyval.node) = nd(p, (yylsp[0]).first_line, "str", 1, (yyvsp[0].node)); }
#line 3792 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 170: /* primary: PKGNAME  */
#line 500 "picoruby-ppism/src/perl_lrama.y"
            { (yyval.node) = nd(p, (yylsp[0]).first_line, "package_name", 0); }
#line 3798 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 171: /* primary: MY myvar  */
#line 502 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = decl(p, "my", one(p, (yyvsp[0].node)), (yylsp[0]).first_line); }
#line 3804 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 172: /* primary: MY DECL_LPAREN myvars ')'  */
#line 503 "picoruby-ppism/src/perl_lrama.y"
                              { (yyval.node) = decl(p, "mylist", (yyvsp[-1].node), (yylsp[-2]).first_line); }
#line 3810 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 173: /* primary: OUR myvar  */
#line 504 "picoruby-ppism/src/perl_lrama.y"
              { (yyval.node) = decl(p, "our", one(p, (yyvsp[0].node)), (yylsp[0]).first_line); }
#line 3816 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 174: /* primary: OUR DECL_LPAREN myvars ')'  */
#line 505 "picoruby-ppism/src/perl_lrama.y"
                               { (yyval.node) = decl(p, "our", (yyvsp[-1].node), (yylsp[-2]).first_line); }
#line 3822 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 175: /* primary: STATE myvar  */
#line 506 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = decl(p, "state", one(p, (yyvsp[0].node)), (yylsp[0]).first_line); }
#line 3828 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 176: /* primary: STATE DECL_LPAREN myvars ')'  */
#line 507 "picoruby-ppism/src/perl_lrama.y"
                                 { (yyval.node) = decl(p, "state", (yyvsp[-1].node), (yylsp[-2]).first_line); }
#line 3834 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 177: /* primary: SIGIL_S deref_target  */
#line 508 "picoruby-ppism/src/perl_lrama.y"
                                        { (yyval.node) = deref(p, (yyvsp[-1].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3840 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 178: /* primary: SIGIL_A deref_target  */
#line 509 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = deref(p, (yyvsp[-1].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3846 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 179: /* primary: SIGIL_H deref_target  */
#line 510 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = deref(p, (yyvsp[-1].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3852 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 180: /* primary: SIGIL_N deref_target  */
#line 511 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = deref(p, (yyvsp[-1].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 3858 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 181: /* primary: AMP AMPNAME  */
#line 512 "picoruby-ppism/src/perl_lrama.y"
                               { (yyval.node) = nd(p, (yylsp[-1]).first_line, "call", 2, (yyvsp[0].node), ary(p)); }
#line 3864 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 182: /* primary: AMP AMPNAME '(' ')'  */
#line 513 "picoruby-ppism/src/perl_lrama.y"
                        { (yyval.node) = nd(p, (yylsp[-3]).first_line, "call", 2, (yyvsp[-2].node), ary(p)); }
#line 3870 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 183: /* primary: AMP AMPNAME '(' lowexpr ')'  */
#line 514 "picoruby-ppism/src/perl_lrama.y"
                                { (yyval.node) = nd(p, (yylsp[-4]).first_line, "call", 2, (yyvsp[-3].node), list_items(p, (yyvsp[-1].node))); }
#line 3876 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 184: /* primary: AMP deref_target  */
#line 515 "picoruby-ppism/src/perl_lrama.y"
                                    { (yyval.node) = nd(p, (yylsp[-1]).first_line, "call_ref", 2, (yyvsp[0].node), ary(p)); }
#line 3882 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 185: /* primary: AMP deref_target '(' ')'  */
#line 516 "picoruby-ppism/src/perl_lrama.y"
                             { (yyval.node) = nd(p, (yylsp[-3]).first_line, "call_ref", 2, (yyvsp[-2].node), ary(p)); }
#line 3888 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 186: /* primary: AMP deref_target '(' lowexpr ')'  */
#line 518 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "call_ref", 2, (yyvsp[-3].node), list_items(p, (yyvsp[-1].node)));
      }
#line 3896 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 187: /* primary: ANONSUB sig_opt block  */
#line 522 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-2]).first_line, "anon_sub", 1, sub_body(p, (yyvsp[-1].node), (yyvsp[0].node), (yylsp[-2]).first_line));
      }
#line 3904 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 188: /* primary: DO block  */
#line 525 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "do_block", 1, (yyvsp[0].node)); }
#line 3910 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 189: /* primary: EVAL block  */
#line 526 "picoruby-ppism/src/perl_lrama.y"
               { (yyval.node) = nd(p, (yylsp[-1]).first_line, "eval_block", 1, (yyvsp[0].node)); }
#line 3916 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 190: /* primary: PRINT_P '(' ')'  */
#line 527 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = print_call(p, (yyvsp[-2].node), mrb_nil_value(), ary(p), (yylsp[-2]).first_line); }
#line 3922 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 191: /* primary: PRINT_P '(' lowexpr ')'  */
#line 529 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = print_call(p, (yyvsp[-3].node), mrb_nil_value(), list_items(p, (yyvsp[-1].node)), (yylsp[-3]).first_line);
      }
#line 3930 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 192: /* primary: PRINT_P '(' fh ')'  */
#line 532 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = print_call(p, (yyvsp[-3].node), (yyvsp[-1].node), ary(p), (yylsp[-3]).first_line); }
#line 3936 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 193: /* primary: PRINT_P '(' fh lowexpr ')'  */
#line 533 "picoruby-ppism/src/perl_lrama.y"
                               { (yyval.node) = print_call(p, (yyvsp[-4].node), (yyvsp[-2].node), list_items(p, (yyvsp[-1].node)), (yylsp[-4]).first_line); }
#line 3942 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 194: /* primary: BLOCKOP_P '(' ')'  */
#line 534 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = block_op(p, (yyvsp[-2].node), mrb_nil_value(), ary(p), (yylsp[-2]).first_line); }
#line 3948 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 195: /* primary: BLOCKOP_P '(' lowexpr ')'  */
#line 536 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = block_op(p, (yyvsp[-3].node), mrb_nil_value(), list_items(p, (yyvsp[-1].node)), (yylsp[-3]).first_line);
      }
#line 3956 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 196: /* primary: BLOCKOP_P '(' bfn ')'  */
#line 539 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = block_op(p, (yyvsp[-3].node), (yyvsp[-1].node), ary(p), (yylsp[-3]).first_line); }
#line 3962 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 197: /* primary: BLOCKOP_P '(' bfn lowexpr ')'  */
#line 540 "picoruby-ppism/src/perl_lrama.y"
                                  { (yyval.node) = block_op(p, (yyvsp[-4].node), (yyvsp[-2].node), list_items(p, (yyvsp[-1].node)), (yylsp[-4]).first_line); }
#line 3968 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 198: /* primary: BLOCKOP_P '(' bfn ',' ')'  */
#line 541 "picoruby-ppism/src/perl_lrama.y"
                              { (yyval.node) = block_op(p, (yyvsp[-4].node), (yyvsp[-2].node), ary(p), (yylsp[-4]).first_line); }
#line 3974 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 199: /* primary: BLOCKOP_P '(' bfn ',' lowexpr ')'  */
#line 543 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = block_op(p, (yyvsp[-5].node), (yyvsp[-3].node), list_items(p, (yyvsp[-1].node)), (yylsp[-5]).first_line);
      }
#line 3982 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 200: /* primary: BLOCKOP_P '(' SORTNAME ')'  */
#line 547 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = block_op(p, (yyvsp[-3].node), nd(p, (yylsp[-3]).first_line, "funcref", 1, (yyvsp[-1].node)), ary(p), (yylsp[-3]).first_line);
      }
#line 3990 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 201: /* primary: BLOCKOP_P '(' SORTNAME lowexpr ')'  */
#line 551 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = block_op(p, (yyvsp[-4].node), nd(p, (yylsp[-4]).first_line, "funcref", 1, (yyvsp[-2].node)), list_items(p, (yyvsp[-1].node)), (yylsp[-4]).first_line);
      }
#line 3998 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 202: /* deref_target: SCALAR  */
#line 558 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "sv", 1, (yyvsp[0].node)); }
#line 4004 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 203: /* deref_target: DEREF_LBRACE DEREF_NAME '}'  */
#line 560 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value v[2];
        v[0] = sym(p, "ident_name");
        v[1] = (yyvsp[-1].node);
        (yyval.node) = keep(p, mrb_ary_new_from_values(p->mrb, 2, v));
      }
#line 4015 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 204: /* deref_target: DEREF_LBRACE lowexpr '}'  */
#line 566 "picoruby-ppism/src/perl_lrama.y"
                             { (yyval.node) = (yyvsp[-1].node); }
#line 4021 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 206: /* fh: FHSCALAR  */
#line 573 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[0]).first_line, "sv", 1, (yyvsp[0].node)); }
#line 4027 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 207: /* fh: FH_LBRACE lowexpr '}'  */
#line 574 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = (yyvsp[-1].node); }
#line 4033 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 208: /* bfn: block  */
#line 578 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "block_fn", 1, (yyvsp[0].node)); }
#line 4039 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 209: /* myvar: SCALAR  */
#line 582 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "sv", 1, (yyvsp[0].node)); }
#line 4045 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 210: /* myvar: ARRAY  */
#line 583 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "av", 1, (yyvsp[0].node)); }
#line 4051 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 211: /* myvar: HASH  */
#line 584 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "hv", 1, (yyvsp[0].node)); }
#line 4057 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 212: /* myvars: %empty  */
#line 589 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 4063 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 213: /* myvars: myvars myvar  */
#line 590 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 4069 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 214: /* myvars: myvars myvar ','  */
#line 591 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[-1].node)); }
#line 4075 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 215: /* localvars: %empty  */
#line 595 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 4081 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 216: /* localvars: localvars post  */
#line 596 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 4087 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 217: /* localvars: localvars post ','  */
#line 597 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[-1].node)); }
#line 4093 "picoruby-ppism/src/perl_lrama.c"
    break;


#line 4097 "picoruby-ppism/src/perl_lrama.c"

      default: break;
    }
  /* User semantic actions sometimes alter yychar, and that requires
     that yytoken be updated with the new translation.  We take the
     approach of translating immediately before every use of yytoken.
     One alternative is translating here after every semantic action,
     but that translation would be missed if the semantic action invokes
     YYABORT, YYACCEPT, or YYERROR immediately after altering yychar or
     if it invokes YYBACKUP.  In the case of YYABORT or YYACCEPT, an
     incorrect destructor might then be invoked immediately.  In the
     case of YYERROR or YYBACKUP, subsequent parser actions might lead
     to an incorrect destructor call or verbose syntax error message
     before the lookahead is translated.  */
  YY_SYMBOL_PRINT ("-> $$ =", YY_CAST (yysymbol_kind_t, yyr1[yyn]), &yyval, &yyloc, p);

  YYPOPSTACK (yylen);

  yylen = 0;

  *++yyvsp = yyval;
  *++yylsp = yyloc;

  /* Now 'shift' the result of the reduction.  Determine what state
     that goes to, based on the state we popped back to and the rule
     number reduced by.  */
  {
    const int yylhs = yyr1[yyn] - YYNTOKENS;
    const int yyi = yypgoto[yylhs] + *yyssp;
    yystate = (0 <= yyi && yyi <= YYLAST && yycheck[yyi] == *yyssp
               ? yytable[yyi]
               : yydefgoto[yylhs]);
  }

  goto yynewstate;


/*--------------------------------------.
| yyerrlab -- here on detecting error.  |
`--------------------------------------*/
yyerrlab:
  /* Make sure we have latest lookahead translation.  See comments at
     user semantic actions for why this is necessary.  */
  yytoken = yychar == YYEMPTY ? YYSYMBOL_YYEMPTY : YYTRANSLATE (yychar);
  /* If not already recovering from an error, report this error.  */
  if (!yyerrstatus)
    {
      ++yynerrs;
      {
        yypcontext_t yyctx
          = {yyssp, yytoken, &yylloc};
        char const *yymsgp = YY_("syntax error");
        int yysyntax_error_status;
        yysyntax_error_status = yysyntax_error (&yymsg_alloc, &yymsg, &yyctx, p);
        if (yysyntax_error_status == 0)
          yymsgp = yymsg;
        else if (yysyntax_error_status == -1)
          {
            if (yymsg != yymsgbuf)
              YYSTACK_FREE (yymsg);
            yymsg = YY_CAST (char *,
                             YYSTACK_ALLOC (YY_CAST (YYSIZE_T, yymsg_alloc)));
            if (yymsg)
              {
                yysyntax_error_status
                  = yysyntax_error (&yymsg_alloc, &yymsg, &yyctx, p);
                yymsgp = yymsg;
              }
            else
              {
                yymsg = yymsgbuf;
                yymsg_alloc = sizeof yymsgbuf;
                yysyntax_error_status = YYENOMEM;
              }
          }
        yyerror (&yylloc, p, yymsgp);
        if (yysyntax_error_status == YYENOMEM)
          YYNOMEM;
      }
    }

  yyerror_range[1] = yylloc;
  if (yyerrstatus == 3)
    {
      /* If just tried and failed to reuse lookahead token after an
         error, discard it.  */

      if (yychar <= YYEOF)
        {
          /* Return failure if at end of input.  */
          if (yychar == YYEOF)
            YYABORT;
        }
      else
        {
          yydestruct ("Error: discarding",
                      yytoken, &yylval, &yylloc, p);
          yychar = YYEMPTY;
        }
    }

  /* Else will try to reuse lookahead token after shifting the error
     token.  */
  goto yyerrlab1;


/*---------------------------------------------------.
| yyerrorlab -- error raised explicitly by YYERROR.  |
`---------------------------------------------------*/
yyerrorlab:
  /* Pacify compilers when the user code never invokes YYERROR and the
     label yyerrorlab therefore never appears in user code.  */
  if (0)
    YYERROR;
  ++yynerrs;

  /* Do not reclaim the symbols of the rule whose action triggered
     this YYERROR.  */
  YYPOPSTACK (yylen);

  yylen = 0;
  YY_STACK_PRINT (yyss, yyssp, p);
  yystate = *yyssp;
  goto yyerrlab1;


/*-------------------------------------------------------------.
| yyerrlab1 -- common code for both syntax error and YYERROR.  |
`-------------------------------------------------------------*/
yyerrlab1:
  yyerrstatus = 3;      /* Each real token shifted decrements this.  */

  /* Pop stack until we find a state that shifts the error token.  */
  for (;;)
    {
      yyn = yypact[yystate];
      if (!yypact_value_is_default (yyn))
        {
          yyn += YYSYMBOL_YYerror;
          if (0 <= yyn && yyn <= YYLAST && yycheck[yyn] == YYSYMBOL_YYerror)
            {
              yyn = yytable[yyn];
              if (0 < yyn)
                break;
            }
        }

      /* Pop the current state because it cannot handle the error token.  */
      if (yyssp == yyss)
        YYABORT;

      yyerror_range[1] = *yylsp;
      yydestruct ("Error: popping",
                  YY_ACCESSING_SYMBOL (yystate), yyvsp, yylsp, p);
      YYPOPSTACK (1);

      yystate = *yyssp;
      YY_STACK_PRINT (yyss, yyssp, p);
    }

  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  *++yyvsp = yylval;
  YY_IGNORE_MAYBE_UNINITIALIZED_END

  yyerror_range[2] = yylloc;
  ++yylsp;
  YYLLOC_DEFAULT (*yylsp, yyerror_range, 2);

  /* Shift the error token.  */
  YY_SYMBOL_PRINT ("Shifting", YY_ACCESSING_SYMBOL (yyn), yyvsp, yylsp, p);


  yystate = yyn;
  goto yynewstate;


/*-------------------------------------.
| yyacceptlab -- YYACCEPT comes here.  |
`-------------------------------------*/
yyacceptlab:
  yyresult = 0;
  goto yyreturnlab;


/*-----------------------------------.
| yyabortlab -- YYABORT comes here.  |
`-----------------------------------*/
yyabortlab:
  yyresult = 1;
  goto yyreturnlab;


/*-----------------------------------------------------------.
| yyexhaustedlab -- YYNOMEM (memory exhaustion) comes here.  |
`-----------------------------------------------------------*/
yyexhaustedlab:
  yyerror (&yylloc, p, YY_("memory exhausted"));
  yyresult = 2;
  goto yyreturnlab;


/*----------------------------------------------------------.
| yyreturnlab -- parsing is finished, clean up and return.  |
`----------------------------------------------------------*/
yyreturnlab:
  if (yychar != YYEMPTY)
    {
      /* Make sure we have latest lookahead translation.  See comments at
         user semantic actions for why this is necessary.  */
      yytoken = YYTRANSLATE (yychar);
      yydestruct ("Cleanup: discarding lookahead",
                  yytoken, &yylval, &yylloc, p);
    }
  /* Do not reclaim the symbols of the rule whose action triggered
     this YYABORT or YYACCEPT.  */
  YYPOPSTACK (yylen);
  YY_STACK_PRINT (yyss, yyssp, p);
  while (yyssp != yyss)
    {
      yydestruct ("Cleanup: popping",
                  YY_ACCESSING_SYMBOL (+*yyssp), yyvsp, yylsp, p);
      YYPOPSTACK (1);
    }
#ifndef yyoverflow
  if (yyss != yyssa)
    YYSTACK_FREE (yyss);
#endif
  if (yymsg != yymsgbuf)
    YYSTACK_FREE (yymsg);
  return yyresult;
}

#line 600 "picoruby-ppism/src/perl_lrama.y"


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

/* $ @ % $# before a target. ${name} is just the scalar $name. */
static mrb_value
deref(ppism_lrama_state *p, mrb_value sigil, mrb_value inner, int line)
{
  if (RSTRING_LEN(sigil) == 1 && RSTRING_PTR(sigil)[0] == '$' && is(p, inner, "ident_name")) {
    return nd(p, line, "sv", 1, mrb_ary_ref(p->mrb, inner, 1));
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
  BK_SLICE,    /* @h{ } */
  BK_DEREF,    /* ${ }, @{ }, &{ } */
  BK_FH        /* print { } */
};

enum { SIG_NONE, SIG_PARAMS, SIG_DEFAULT };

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
  "ref", "close", "exit", "chdir", "rmdir", "readline", "quotemeta", "fc", "lock", NULL
};
static const char *const OTHER_BUILTINS[] = {
  "my", "our", "local", "state", "sub", "do", "eval", "__PACKAGE__", NULL
};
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

/* What a word means depends on where it stands, in the order the descent
 * parser asks: what the token before makes of it, then the statement words,
 * then the word operators (x, eq, ...) after a value, then parse_word. */
static int
classify_word(ppism_lrama_state *p, mrb_value w)
{
  mrb_value next = ahead(p, 0);

  if (p->prev == SUBDEF) return NAME;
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
  if ((p->prev == LAST || p->prev == NEXT || p->prev == REDO) &&
      !str_in(w, MODIFIERS) && !str_in(w, LOW_OPS)) {
    return LOOPLABEL;
  }
  if (after_print(p) && (str_is(w, "STDOUT") || str_is(w, "STDERR") || str_is(w, "STDIN") || upper_word(w)) &&
      !tok_op(p, next, "(") && !tok_op(p, next, ",")) {
    return FHWORD;
  }
  if (after_sort(p) && !tok_op(p, next, "(") && !builtin_word(w)) return SORTNAME;

  if (p->stmt_start) {
    if (tok_op(p, next, ":") && !builtin_word(w)) return LABEL;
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
  if (str_is(w, "not")) return NOT;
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
  if (tok_op(p, next, "->") && !builtin_word(w)) return CLASSWORD;
  if (tok_op(p, next, "(")) return FUNC;
  if (str_in(w, NAMED_UNARY)) {
    if (list_end(p, next) || tok_op(p, next, ",") || tok_op(p, next, "=") || tok_op(p, next, "?") ||
        binop_after_word(p)) {
      return WORD0;
    }
    return UNIOP;
  }
  return (list_end(p, next) || tok_op(p, next, "=") || binop_after_word(p)) ? WORD0 : LISTOP;
}

/* '{' is a block, an anonymous hash or a subscript by what stands before
 * it, as the descent parser knows it from where it is. Pushes the kind. */
static int
classify_lbrace(ppism_lrama_state *p)
{
  int k;
  if (p->prev == ARROW || p->prev == SCALAR ||
      ((p->prev == ']' || p->prev == '}') &&
       (p->closed == BK_SUBSCR || p->closed == BK_SUB || p->closed == BK_DEREF))) {
    open_bracket(p, BK_SUB);
    return SUB_LBRACE;
  }
  if (p->prev == ARRAY) {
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
  else if (p->prev == ELSE || p->prev == TRY || p->prev == FINALLY || p->prev == NAME || p->prev == PKG_NAME) {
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
  if (str_is(v, "||") || str_is(v, "//")) return OROR;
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

/* use/no only change pragmas, so the descent parser drops the statement;
 * use parent/base becomes [:use_parent, names, line]. Returns USE_PARENT
 * with the node, or 0 once the statement's tokens are skipped. */
static int
read_use(ppism_lrama_state *p, YYSTYPE *lval, int line)
{
  mrb_value names = mrb_nil_value();
  mrb_value t = ahead(p, 0);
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
    if (tok_type(p, t, p->s_str) && !(RSTRING_LEN(tok_val(p, t)) > 0 && RSTRING_PTR(tok_val(p, t))[0] == '-')) {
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

/* Inside a signature's parentheses the descent parser takes the variables
 * and the defaults after = or //=, and steps over everything else (a
 * prototype such as ($$) or the commas). Returns the kind, or 0 to drop. */
static int
signature_token(ppism_lrama_state *p, mrb_value tok)
{
  if (p->sig_state == SIG_DEFAULT) {
    if (tok_op(p, tok, ",")) {
      p->sig_state = SIG_PARAMS;
      p->sig_after_var = FALSE;
      return 0;
    }
    return -1;
  }
  if (tok_op(p, tok, ")")) return -1;
  if (tok_type(p, tok, p->s_scalar) || tok_type(p, tok, p->s_array) || tok_type(p, tok, p->s_hash)) {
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

    /* package NAME VERSION: the version is dropped. */
    if (p->skip_version && (tok_type(p, tok, p->s_num) || tok_type(p, tok, p->s_str))) continue;
    p->skip_version = FALSE;

    if (p->stmt_start && tok_type(p, tok, p->s_ident) && (str_is(val, "use") || str_is(val, "no"))) {
      kind = read_use(p, lval, line);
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
  case METHNAME: case AMPNAME: case PKGNAME: case DEREF_STAR: case ISACLASS:
    p->value_end = TRUE;
    break;
  case '}':
    p->value_end = p->closed == BK_SUB || p->closed == BK_SLICE || p->closed == BK_DEREF ||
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

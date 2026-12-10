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
#line 15 "picoruby-ppism/src/perl_lrama.y"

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
    DSTR = 260,                    /* DSTR  */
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
    ASSIGN = 271,                  /* ASSIGN  */
    OROR = 272,                    /* OROR  */
    ANDAND = 273,                  /* ANDAND  */
    EQOP = 274,                    /* EQOP  */
    RELOP = 275,                   /* RELOP  */
    CONCAT = 276,                  /* CONCAT  */
    MULOP = 277,                   /* MULOP  */
    POW = 278,                     /* POW  */
    INC = 279,                     /* INC  */
    DEC = 280,                     /* DEC  */
    DOTDOT = 281,                  /* DOTDOT  */
    IF = 282,                      /* IF  */
    UNLESS = 283,                  /* UNLESS  */
    WHILE = 284,                   /* WHILE  */
    UNTIL = 285,                   /* UNTIL  */
    FOR = 286,                     /* FOR  */
    SUB = 287,                     /* SUB  */
    RETURN = 288,                  /* RETURN  */
    LAST = 289,                    /* LAST  */
    NEXT = 290,                    /* NEXT  */
    ELSIF = 291,                   /* ELSIF  */
    ELSE = 292,                    /* ELSE  */
    MOD_IF = 293,                  /* MOD_IF  */
    MOD_UNLESS = 294,              /* MOD_UNLESS  */
    MOD_WHILE = 295,               /* MOD_WHILE  */
    MOD_UNTIL = 296,               /* MOD_UNTIL  */
    MOD_FOR = 297,                 /* MOD_FOR  */
    MY = 298,                      /* MY  */
    OR = 299,                      /* OR  */
    XOR = 300,                     /* XOR  */
    AND = 301,                     /* AND  */
    NOT = 302,                     /* NOT  */
    BADTOK = 303,                  /* BADTOK  */
    LOWEST = 304,                  /* LOWEST  */
    UMINUS = 305                   /* UMINUS  */
  };
  typedef enum yytokentype yytoken_kind_t;
#endif

/* Value type.  */

#if ! defined YYSTYPE && ! defined YYSTYPE_IS_DECLARED
union YYSTYPE
{
#line 28 "picoruby-ppism/src/perl_lrama.y"

  mrb_value node;

#line 186 "picoruby-ppism/src/perl_lrama.c"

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
static mrb_value qw_list(ppism_lrama_state *p, mrb_value words, int line);
static mrb_value modifier(ppism_lrama_state *p, const char *kw, mrb_value stmt, mrb_value cond, int line);


/* Symbol kind.  */
enum yysymbol_kind_t
{
  YYSYMBOL_YYEMPTY = -2,
  YYSYMBOL_YYEOF = 0,                      /* "end of file"  */
  YYSYMBOL_YYerror = 1,                    /* error  */
  YYSYMBOL_YYUNDEF = 2,                    /* "invalid token"  */
  YYSYMBOL_NUM = 3,                        /* NUM  */
  YYSYMBOL_STR = 4,                        /* STR  */
  YYSYMBOL_DSTR = 5,                       /* DSTR  */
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
  YYSYMBOL_ASSIGN = 16,                    /* ASSIGN  */
  YYSYMBOL_OROR = 17,                      /* OROR  */
  YYSYMBOL_ANDAND = 18,                    /* ANDAND  */
  YYSYMBOL_EQOP = 19,                      /* EQOP  */
  YYSYMBOL_RELOP = 20,                     /* RELOP  */
  YYSYMBOL_CONCAT = 21,                    /* CONCAT  */
  YYSYMBOL_MULOP = 22,                     /* MULOP  */
  YYSYMBOL_POW = 23,                       /* POW  */
  YYSYMBOL_INC = 24,                       /* INC  */
  YYSYMBOL_DEC = 25,                       /* DEC  */
  YYSYMBOL_DOTDOT = 26,                    /* DOTDOT  */
  YYSYMBOL_IF = 27,                        /* IF  */
  YYSYMBOL_UNLESS = 28,                    /* UNLESS  */
  YYSYMBOL_WHILE = 29,                     /* WHILE  */
  YYSYMBOL_UNTIL = 30,                     /* UNTIL  */
  YYSYMBOL_FOR = 31,                       /* FOR  */
  YYSYMBOL_SUB = 32,                       /* SUB  */
  YYSYMBOL_RETURN = 33,                    /* RETURN  */
  YYSYMBOL_LAST = 34,                      /* LAST  */
  YYSYMBOL_NEXT = 35,                      /* NEXT  */
  YYSYMBOL_ELSIF = 36,                     /* ELSIF  */
  YYSYMBOL_ELSE = 37,                      /* ELSE  */
  YYSYMBOL_MOD_IF = 38,                    /* MOD_IF  */
  YYSYMBOL_MOD_UNLESS = 39,                /* MOD_UNLESS  */
  YYSYMBOL_MOD_WHILE = 40,                 /* MOD_WHILE  */
  YYSYMBOL_MOD_UNTIL = 41,                 /* MOD_UNTIL  */
  YYSYMBOL_MOD_FOR = 42,                   /* MOD_FOR  */
  YYSYMBOL_MY = 43,                        /* MY  */
  YYSYMBOL_OR = 44,                        /* OR  */
  YYSYMBOL_XOR = 45,                       /* XOR  */
  YYSYMBOL_AND = 46,                       /* AND  */
  YYSYMBOL_NOT = 47,                       /* NOT  */
  YYSYMBOL_48_ = 48,                       /* '+'  */
  YYSYMBOL_49_ = 49,                       /* '-'  */
  YYSYMBOL_50_ = 50,                       /* '!'  */
  YYSYMBOL_BADTOK = 51,                    /* BADTOK  */
  YYSYMBOL_LOWEST = 52,                    /* LOWEST  */
  YYSYMBOL_53_ = 53,                       /* ','  */
  YYSYMBOL_54_ = 54,                       /* ':'  */
  YYSYMBOL_55_ = 55,                       /* '?'  */
  YYSYMBOL_UMINUS = 56,                    /* UMINUS  */
  YYSYMBOL_57_ = 57,                       /* ';'  */
  YYSYMBOL_58_ = 58,                       /* '{'  */
  YYSYMBOL_59_ = 59,                       /* '}'  */
  YYSYMBOL_60_ = 60,                       /* '('  */
  YYSYMBOL_61_ = 61,                       /* ')'  */
  YYSYMBOL_62_ = 62,                       /* '['  */
  YYSYMBOL_63_ = 63,                       /* ']'  */
  YYSYMBOL_YYACCEPT = 64,                  /* $accept  */
  YYSYMBOL_program = 65,                   /* program  */
  YYSYMBOL_body = 66,                      /* body  */
  YYSYMBOL_stmts = 67,                     /* stmts  */
  YYSYMBOL_block = 68,                     /* block  */
  YYSYMBOL_simple = 69,                    /* simple  */
  YYSYMBOL_base = 70,                      /* base  */
  YYSYMBOL_compound = 71,                  /* compound  */
  YYSYMBOL_cond = 72,                      /* cond  */
  YYSYMBOL_elsifs = 73,                    /* elsifs  */
  YYSYMBOL_else_opt = 74,                  /* else_opt  */
  YYSYMBOL_foreach_list = 75,              /* foreach_list  */
  YYSYMBOL_opt_expr = 76,                  /* opt_expr  */
  YYSYMBOL_lowexpr = 77,                   /* lowexpr  */
  YYSYMBOL_comma = 78,                     /* comma  */
  YYSYMBOL_items = 79,                     /* items  */
  YYSYMBOL_expr = 80,                      /* expr  */
  YYSYMBOL_term = 81,                      /* term  */
  YYSYMBOL_primary = 82,                   /* primary  */
  YYSYMBOL_myvar = 83,                     /* myvar  */
  YYSYMBOL_myvars = 84                     /* myvars  */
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
typedef yytype_uint8 yy_state_t;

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
#define YYLAST   441

/* YYNTOKENS -- Number of terminals.  */
#define YYNTOKENS  64
/* YYNNTS -- Number of nonterminals.  */
#define YYNNTS  21
/* YYNRULES -- Number of rules.  */
#define YYNRULES  93
/* YYNSTATES -- Number of states.  */
#define YYNSTATES  168

/* YYMAXUTOK -- Last valid token kind.  */
#define YYMAXUTOK   305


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
       2,     2,     2,    50,     2,     2,     2,     2,     2,     2,
      60,    61,     2,    48,    53,    49,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,    54,    57,
       2,     2,     2,    55,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,    62,     2,    63,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,    58,     2,    59,     2,     2,     2,     2,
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
      45,    46,    47,    51,    52,    56
};

#if YYDEBUG
/* YYRLINE[YYN] -- Source line where rule number YYN was defined.  */
static const yytype_int16 yyrline[] =
{
       0,   105,   105,   110,   111,   115,   116,   117,   118,   122,
     126,   127,   128,   129,   130,   131,   135,   136,   137,   138,
     139,   143,   149,   156,   157,   161,   166,   170,   175,   179,
     183,   187,   188,   192,   193,   197,   198,   202,   203,   209,
     210,   211,   212,   213,   219,   220,   221,   222,   226,   227,
     231,   232,   233,   234,   235,   236,   237,   238,   239,   240,
     241,   242,   243,   244,   245,   246,   250,   251,   256,   257,
     258,   259,   260,   264,   265,   266,   267,   268,   269,   270,
     271,   272,   273,   279,   280,   281,   282,   283,   287,   288,
     289,   294,   295,   296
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
  "\"end of file\"", "error", "\"invalid token\"", "NUM", "STR", "DSTR",
  "SCALAR", "ARRAY", "HASH", "ARYLEN", "QW", "FUNC", "WORD0", "UNIOP",
  "LISTOP", "NAME", "ASSIGN", "OROR", "ANDAND", "EQOP", "RELOP", "CONCAT",
  "MULOP", "POW", "INC", "DEC", "DOTDOT", "IF", "UNLESS", "WHILE", "UNTIL",
  "FOR", "SUB", "RETURN", "LAST", "NEXT", "ELSIF", "ELSE", "MOD_IF",
  "MOD_UNLESS", "MOD_WHILE", "MOD_UNTIL", "MOD_FOR", "MY", "OR", "XOR",
  "AND", "NOT", "'+'", "'-'", "'!'", "BADTOK", "LOWEST", "','", "':'",
  "'?'", "UMINUS", "';'", "'{'", "'}'", "'('", "')'", "'['", "']'",
  "$accept", "program", "body", "stmts", "block", "simple", "base",
  "compound", "cond", "elsifs", "else_opt", "foreach_list", "opt_expr",
  "lowexpr", "comma", "items", "expr", "term", "primary", "myvar",
  "myvars", YY_NULLPTR
};

static const char *
yysymbol_name (yysymbol_kind_t yysymbol)
{
  return yytname[yysymbol];
}
#endif

#define YYPACT_NINF (-55)

#define yypact_value_is_default(Yyn) \
  ((Yyn) == YYPACT_NINF)

#define YYTABLE_NINF (-1)

#define yytable_value_is_error(Yyn) \
  ((Yyn) == YYTABLE_NINF)

/* YYPACT[STATE-NUM] -- Index in YYTABLE of the portion describing
   STATE-NUM.  */
static const yytype_int16 yypact[] =
{
     -55,    23,   -55,   239,   -55,   -55,   -55,   -55,   -15,   -55,
     -55,   -55,    -1,   -55,   324,   324,   376,   376,    25,    25,
      25,    25,    48,    82,   297,   -55,   -55,    21,   297,   324,
     324,   324,   -55,    39,   -20,   -55,   -55,    71,   -55,    53,
     120,    69,    11,   297,   153,    81,   -55,   -55,   -55,   297,
      55,    55,    55,    55,    47,   116,   297,    55,    71,   -55,
     -55,   -55,   -55,   -55,   -55,   -55,   -55,   -55,   -55,   172,
     297,   297,   297,   297,   297,   -55,   297,   297,   297,   324,
     324,   324,   324,   324,   324,   324,   324,   324,   324,   324,
     324,   324,   324,   -55,   -55,    49,   -55,   175,   214,   -55,
     -55,   -55,   -55,   -55,   180,    55,    47,    54,   232,   -55,
       1,   -55,    71,    71,    71,    71,    71,    72,    72,   -55,
     386,   386,    12,    -8,    35,    81,   103,   -55,   189,   103,
     103,   386,   342,   -55,   -55,   -55,   -55,    68,   -11,   -11,
     -55,   271,   -55,    55,   297,    55,   -55,    75,   324,   -55,
      25,    55,   -55,   -55,   -55,   -55,    74,    71,   -55,   -55,
     386,    55,   -55,   297,   -55,    83,    55,   -55
};

/* YYDEFACT[STATE-NUM] -- Default reduction number in state STATE-NUM.
   Performed when YYTABLE does not specify something else to do.  Zero
   means the default is an error.  */
static const yytype_int8 yydefact[] =
{
       5,     0,     2,     3,     1,    73,    74,    75,    76,    78,
      79,    80,     0,    85,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    17,    19,    20,     0,     0,     0,
       0,     0,     6,     0,     4,    10,     7,    16,    43,    46,
      44,    50,    68,     0,     0,    67,    66,    71,    72,     0,
       0,     0,     0,     0,     0,     0,    37,     0,    18,    88,
      89,    90,    91,    86,    42,    54,    53,    52,    81,     0,
       0,     0,     0,     0,     0,     8,     0,     0,     0,    47,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      45,     0,     0,    69,    70,     0,    83,     0,     0,     5,
      31,    31,    23,    24,     0,     0,     0,     0,    38,    29,
       0,    82,    11,    12,    13,    14,    15,    39,    40,    41,
      49,    65,    62,    61,    60,    59,    58,    55,    63,    56,
      57,    48,     0,    51,    77,    84,    30,     0,    33,    33,
      35,     0,    26,     0,    37,     0,    87,    92,     0,     9,
       0,     0,    21,    22,    36,    25,     0,    38,    27,    93,
      64,     0,    34,    37,    32,     0,     0,    28
};

/* YYPGOTO[NTERM-NUM].  */
static const yytype_int16 yypgoto[] =
{
     -55,   -55,    36,   -55,   -47,   -55,   -55,   -55,   -18,    42,
       6,    46,   -54,    77,   146,   -55,   -14,    22,   -55,   -31,
     -55
};

/* YYDEFGOTO[NTERM-NUM].  */
static const yytype_uint8 yydefgoto[] =
{
       0,     1,     2,     3,   100,    34,    35,    36,    50,   138,
     152,   105,   107,   157,    38,    39,    40,    41,    42,    63,
     110
};

/* YYTABLE[YYPACT[STATE-NUM]] -- What to do in state STATE-NUM.  If
   positive, shift that token.  If negative, reduce the rule whose
   number is the opposite.  If YYTABLE_NINF, syntax error.  */
static const yytype_int16 yytable[] =
{
      45,    51,    52,    53,   101,   102,   103,    59,    60,    61,
     109,    83,    84,    85,    86,    65,    66,    67,    70,    71,
      72,    73,    74,     4,   106,   150,   151,    59,    60,    61,
      82,    83,    84,    85,    86,    93,    94,    75,    47,    48,
      88,    89,     5,     6,     7,     8,     9,    43,    10,    11,
      12,    13,    14,    15,    54,    84,    85,    86,   142,    44,
      88,    89,   146,    16,    17,   120,   121,   122,   123,   124,
     125,   126,   127,   128,   129,   130,   131,   132,   133,   147,
      37,    62,    27,    88,    89,    49,    28,    29,    30,    31,
     156,    55,    92,    76,    77,    78,   155,    57,   158,    33,
      68,    58,    85,    86,   162,    64,    79,   104,    56,   165,
      69,   144,   134,    99,   164,    76,    77,    78,    78,   167,
      95,    97,    59,    60,    61,    86,    98,   149,   159,    88,
      89,   163,   161,   108,   160,   137,    80,    81,    82,    83,
      84,    85,    86,   139,   166,   153,    87,   112,   113,   114,
     115,   116,   143,   117,   118,   119,     5,     6,     7,     8,
       9,    46,    10,    11,    12,    13,    14,    15,    88,    89,
       0,     0,     0,    90,     0,    91,     0,    16,    17,     0,
       0,   141,     0,     5,     6,     7,     8,     9,     0,    10,
      11,    12,    13,    14,    15,     0,    27,     0,     0,     0,
      28,    29,    30,    31,    16,    17,    81,    82,    83,    84,
      85,    86,     0,    33,    96,    -1,    76,    77,    78,    76,
      77,    78,     0,    27,     0,     0,     0,    28,    29,    30,
      31,     0,     0,   111,     0,     0,   135,    88,    89,     0,
      33,   140,     5,     6,     7,     8,     9,     0,    10,    11,
      12,    13,    14,    15,     0,     0,     0,     0,    76,    77,
      78,     0,     0,    16,    17,     0,    18,    19,    20,    21,
      22,    23,    24,    25,    26,   136,    76,    77,    78,     0,
       0,     0,    27,     0,     0,     0,    28,    29,    30,    31,
       0,     0,     0,   145,     0,     0,    32,     0,     0,    33,
       5,     6,     7,     8,     9,     0,    10,    11,    12,    13,
      14,    15,     0,     0,     0,    76,    77,    78,     0,     0,
       0,    16,    17,     0,     0,     0,     0,     5,     6,     7,
       8,     9,   154,    10,    11,    12,    13,    14,    15,     0,
      27,     0,     0,     0,    28,    29,    30,    31,    16,    17,
       0,     0,     0,     0,     0,     0,     0,    33,    80,    81,
      82,    83,    84,    85,    86,     0,     0,    27,    87,     0,
       0,     0,    29,    30,    31,     0,     0,     0,     0,     5,
       6,     7,     8,     9,    33,    10,    11,    12,    13,     0,
      88,    89,     0,     0,     0,     0,   148,    91,     0,     0,
      16,    17,    80,    81,    82,    83,    84,    85,    86,     0,
       0,     0,    87,     0,     0,     0,     0,     0,     0,    27,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,    88,    89,    33,     0,     0,     0,
       0,    91
};

static const yytype_int16 yycheck[] =
{
      14,    19,    20,    21,    51,    52,    53,     6,     7,     8,
      57,    19,    20,    21,    22,    29,    30,    31,    38,    39,
      40,    41,    42,     0,    55,    36,    37,     6,     7,     8,
      18,    19,    20,    21,    22,    24,    25,    57,    16,    17,
      48,    49,     3,     4,     5,     6,     7,    62,     9,    10,
      11,    12,    13,    14,     6,    20,    21,    22,   105,    60,
      48,    49,    61,    24,    25,    79,    80,    81,    82,    83,
      84,    85,    86,    87,    88,    89,    90,    91,    92,   110,
       3,    60,    43,    48,    49,    60,    47,    48,    49,    50,
     144,    43,    23,    44,    45,    46,   143,    15,   145,    60,
      61,    24,    21,    22,   151,    28,    53,    60,    60,   163,
      33,    57,    63,    58,   161,    44,    45,    46,    46,   166,
      43,    44,     6,     7,     8,    22,    49,    59,    53,    48,
      49,    57,   150,    56,   148,    99,    16,    17,    18,    19,
      20,    21,    22,   101,    61,   139,    26,    70,    71,    72,
      73,    74,   106,    76,    77,    78,     3,     4,     5,     6,
       7,    15,     9,    10,    11,    12,    13,    14,    48,    49,
      -1,    -1,    -1,    53,    -1,    55,    -1,    24,    25,    -1,
      -1,   104,    -1,     3,     4,     5,     6,     7,    -1,     9,
      10,    11,    12,    13,    14,    -1,    43,    -1,    -1,    -1,
      47,    48,    49,    50,    24,    25,    17,    18,    19,    20,
      21,    22,    -1,    60,    61,    26,    44,    45,    46,    44,
      45,    46,    -1,    43,    -1,    -1,    -1,    47,    48,    49,
      50,    -1,    -1,    61,    -1,    -1,    61,    48,    49,    -1,
      60,    61,     3,     4,     5,     6,     7,    -1,     9,    10,
      11,    12,    13,    14,    -1,    -1,    -1,    -1,    44,    45,
      46,    -1,    -1,    24,    25,    -1,    27,    28,    29,    30,
      31,    32,    33,    34,    35,    61,    44,    45,    46,    -1,
      -1,    -1,    43,    -1,    -1,    -1,    47,    48,    49,    50,
      -1,    -1,    -1,    61,    -1,    -1,    57,    -1,    -1,    60,
       3,     4,     5,     6,     7,    -1,     9,    10,    11,    12,
      13,    14,    -1,    -1,    -1,    44,    45,    46,    -1,    -1,
      -1,    24,    25,    -1,    -1,    -1,    -1,     3,     4,     5,
       6,     7,    61,     9,    10,    11,    12,    13,    14,    -1,
      43,    -1,    -1,    -1,    47,    48,    49,    50,    24,    25,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    60,    16,    17,
      18,    19,    20,    21,    22,    -1,    -1,    43,    26,    -1,
      -1,    -1,    48,    49,    50,    -1,    -1,    -1,    -1,     3,
       4,     5,     6,     7,    60,     9,    10,    11,    12,    -1,
      48,    49,    -1,    -1,    -1,    -1,    54,    55,    -1,    -1,
      24,    25,    16,    17,    18,    19,    20,    21,    22,    -1,
      -1,    -1,    26,    -1,    -1,    -1,    -1,    -1,    -1,    43,
      -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,    -1,
      -1,    -1,    -1,    -1,    48,    49,    60,    -1,    -1,    -1,
      -1,    55
};

/* YYSTOS[STATE-NUM] -- The symbol kind of the accessing symbol of
   state STATE-NUM.  */
static const yytype_int8 yystos[] =
{
       0,    65,    66,    67,     0,     3,     4,     5,     6,     7,
       9,    10,    11,    12,    13,    14,    24,    25,    27,    28,
      29,    30,    31,    32,    33,    34,    35,    43,    47,    48,
      49,    50,    57,    60,    69,    70,    71,    77,    78,    79,
      80,    81,    82,    62,    60,    80,    78,    81,    81,    60,
      72,    72,    72,    72,     6,    43,    60,    15,    77,     6,
       7,     8,    60,    83,    77,    80,    80,    80,    61,    77,
      38,    39,    40,    41,    42,    57,    44,    45,    46,    53,
      16,    17,    18,    19,    20,    21,    22,    26,    48,    49,
      53,    55,    23,    24,    25,    77,    61,    77,    77,    58,
      68,    68,    68,    68,    60,    75,    83,    76,    77,    68,
      84,    61,    77,    77,    77,    77,    77,    77,    77,    77,
      80,    80,    80,    80,    80,    80,    80,    80,    80,    80,
      80,    80,    80,    80,    63,    61,    61,    66,    73,    73,
      61,    77,    68,    75,    57,    61,    61,    83,    54,    59,
      36,    37,    74,    74,    61,    68,    76,    77,    68,    53,
      80,    72,    68,    57,    68,    76,    61,    68
};

/* YYR1[RULE-NUM] -- Symbol kind of the left-hand side of rule RULE-NUM.  */
static const yytype_int8 yyr1[] =
{
       0,    64,    65,    66,    66,    67,    67,    67,    67,    68,
      69,    69,    69,    69,    69,    69,    70,    70,    70,    70,
      70,    71,    71,    71,    71,    71,    71,    71,    71,    71,
      72,    73,    73,    74,    74,    75,    75,    76,    76,    77,
      77,    77,    77,    77,    78,    78,    78,    78,    79,    79,
      80,    80,    80,    80,    80,    80,    80,    80,    80,    80,
      80,    80,    80,    80,    80,    80,    80,    80,    81,    81,
      81,    81,    81,    82,    82,    82,    82,    82,    82,    82,
      82,    82,    82,    82,    82,    82,    82,    82,    83,    83,
      83,    84,    84,    84
};

/* YYR2[RULE-NUM] -- Number of symbols on the right-hand side of rule RULE-NUM.  */
static const yytype_int8 yyr2[] =
{
       0,     2,     1,     1,     2,     0,     2,     2,     3,     3,
       1,     3,     3,     3,     3,     3,     1,     1,     2,     1,
       1,     5,     5,     3,     3,     5,     4,     5,     9,     3,
       3,     0,     4,     0,     2,     2,     3,     0,     1,     3,
       3,     3,     2,     1,     1,     2,     1,     2,     3,     3,
       1,     3,     2,     2,     2,     3,     3,     3,     3,     3,
       3,     3,     3,     3,     5,     3,     2,     2,     1,     2,
       2,     2,     2,     1,     1,     1,     1,     4,     1,     1,
       1,     2,     3,     3,     4,     1,     2,     4,     1,     1,
       1,     0,     2,     3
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



#line 1654 "picoruby-ppism/src/perl_lrama.c"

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
#line 105 "picoruby-ppism/src/perl_lrama.y"
         { p->result = nd(p, 1, "block", 1, (yyvsp[0].node)); }
#line 1869 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 4: /* body: stmts simple  */
#line 111 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 1875 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 5: /* stmts: %empty  */
#line 115 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 1881 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 7: /* stmts: stmts compound  */
#line 117 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 1887 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 8: /* stmts: stmts simple ';'  */
#line 118 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[-1].node)); }
#line 1893 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 9: /* block: '{' body '}'  */
#line 122 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-2]).first_line, "block", 1, (yyvsp[-1].node)); }
#line 1899 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 11: /* simple: simple MOD_IF lowexpr  */
#line 127 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = modifier(p, "if", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 1905 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 12: /* simple: simple MOD_UNLESS lowexpr  */
#line 128 "picoruby-ppism/src/perl_lrama.y"
                              { (yyval.node) = modifier(p, "unless", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 1911 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 13: /* simple: simple MOD_WHILE lowexpr  */
#line 129 "picoruby-ppism/src/perl_lrama.y"
                             { (yyval.node) = modifier(p, "while", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 1917 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 14: /* simple: simple MOD_UNTIL lowexpr  */
#line 130 "picoruby-ppism/src/perl_lrama.y"
                             { (yyval.node) = modifier(p, "until", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 1923 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 15: /* simple: simple MOD_FOR lowexpr  */
#line 131 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = modifier(p, "for", (yyvsp[-2].node), (yyvsp[0].node), (yylsp[-1]).first_line); }
#line 1929 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 17: /* base: RETURN  */
#line 136 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "return", 1, mrb_nil_value()); }
#line 1935 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 18: /* base: RETURN lowexpr  */
#line 137 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "return", 1, (yyvsp[0].node)); }
#line 1941 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 19: /* base: LAST  */
#line 138 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "last", 0); }
#line 1947 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 20: /* base: NEXT  */
#line 139 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "next", 0); }
#line 1953 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 21: /* compound: IF cond block elsifs else_opt  */
#line 144 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value clauses = one(p, pair(p, (yyvsp[-3].node), (yyvsp[-2].node)));
        mrb_ary_concat(p->mrb, clauses, (yyvsp[-1].node));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "if", 2, clauses, (yyvsp[0].node));
      }
#line 1963 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 22: /* compound: UNLESS cond block elsifs else_opt  */
#line 150 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value c = nd(p, (yylsp[-4]).first_line, "not", 1, (yyvsp[-3].node));
        mrb_value clauses = one(p, pair(p, c, (yyvsp[-2].node)));
        mrb_ary_concat(p->mrb, clauses, (yyvsp[-1].node));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "if", 2, clauses, (yyvsp[0].node));
      }
#line 1974 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 23: /* compound: WHILE cond block  */
#line 156 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-2]).first_line, "while", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 1980 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 24: /* compound: UNTIL cond block  */
#line 158 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-2]).first_line, "while", 2, nd(p, (yylsp[-2]).first_line, "not", 1, (yyvsp[-1].node)), (yyvsp[0].node));
      }
#line 1988 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 25: /* compound: FOR MY myvar foreach_list block  */
#line 162 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value var = nd(p, (yylsp[-4]).first_line, "my", 1, one(p, (yyvsp[-2].node)));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "foreach", 3, var, (yyvsp[-1].node), (yyvsp[0].node));
      }
#line 1997 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 26: /* compound: FOR SCALAR foreach_list block  */
#line 167 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-3]).first_line, "foreach", 3, nd(p, (yylsp[-2]).first_line, "sv", 1, (yyvsp[-2].node)), (yyvsp[-1].node), (yyvsp[0].node));
      }
#line 2005 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 27: /* compound: FOR '(' lowexpr ')' block  */
#line 171 "picoruby-ppism/src/perl_lrama.y"
      {
        mrb_value var = nd(p, (yylsp[-4]).first_line, "sv", 1, str(p, "_"));
        (yyval.node) = nd(p, (yylsp[-4]).first_line, "foreach", 3, var, as_list(p, (yyvsp[-2].node), (yylsp[-4]).first_line), (yyvsp[0].node));
      }
#line 2014 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 28: /* compound: FOR '(' opt_expr ';' opt_expr ';' opt_expr ')' block  */
#line 176 "picoruby-ppism/src/perl_lrama.y"
      {
        (yyval.node) = nd(p, (yylsp[-8]).first_line, "cfor", 4, (yyvsp[-6].node), (yyvsp[-4].node), (yyvsp[-2].node), (yyvsp[0].node));
      }
#line 2022 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 29: /* compound: SUB NAME block  */
#line 179 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-2]).first_line, "sub", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2028 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 30: /* cond: '(' lowexpr ')'  */
#line 183 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = (yyvsp[-1].node); }
#line 2034 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 31: /* elsifs: %empty  */
#line 187 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 2040 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 32: /* elsifs: elsifs ELSIF cond block  */
#line 188 "picoruby-ppism/src/perl_lrama.y"
                            { (yyval.node) = push(p, (yyvsp[-3].node), pair(p, (yyvsp[-1].node), (yyvsp[0].node))); }
#line 2046 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 33: /* else_opt: %empty  */
#line 192 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = mrb_nil_value(); }
#line 2052 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 34: /* else_opt: ELSE block  */
#line 193 "picoruby-ppism/src/perl_lrama.y"
               { (yyval.node) = (yyvsp[0].node); }
#line 2058 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 35: /* foreach_list: '(' ')'  */
#line 197 "picoruby-ppism/src/perl_lrama.y"
            { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, ary(p)); }
#line 2064 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 36: /* foreach_list: '(' lowexpr ')'  */
#line 198 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = as_list(p, (yyvsp[-1].node), (yylsp[-2]).first_line); }
#line 2070 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 37: /* opt_expr: %empty  */
#line 202 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = mrb_nil_value(); }
#line 2076 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 39: /* lowexpr: lowexpr OR lowexpr  */
#line 209 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = nd(p, (yylsp[0]).first_line, "or", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2082 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 40: /* lowexpr: lowexpr XOR lowexpr  */
#line 210 "picoruby-ppism/src/perl_lrama.y"
                        { (yyval.node) = nd(p, (yylsp[0]).first_line, "binop", 3, str(p, "xor"), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2088 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 41: /* lowexpr: lowexpr AND lowexpr  */
#line 211 "picoruby-ppism/src/perl_lrama.y"
                        { (yyval.node) = nd(p, (yylsp[0]).first_line, "and", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2094 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 42: /* lowexpr: NOT lowexpr  */
#line 212 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = nd(p, (yylsp[-1]).first_line, "not", 1, (yyvsp[0].node)); }
#line 2100 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 45: /* comma: expr ','  */
#line 220 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, one(p, (yyvsp[-1].node))); }
#line 2106 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 46: /* comma: items  */
#line 221 "picoruby-ppism/src/perl_lrama.y"
                       { (yyval.node) = nd(p, (yylsp[0]).first_line, "list", 1, (yyvsp[0].node)); }
#line 2112 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 47: /* comma: items ','  */
#line 222 "picoruby-ppism/src/perl_lrama.y"
              { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, (yyvsp[-1].node)); }
#line 2118 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 48: /* items: expr ',' expr  */
#line 226 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = push(p, one(p, (yyvsp[-2].node)), (yyvsp[0].node)); }
#line 2124 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 49: /* items: items ',' expr  */
#line 227 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2130 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 51: /* expr: term POW expr  */
#line 232 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = nd(p, (yylsp[-2]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2136 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 52: /* expr: '!' expr  */
#line 233 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[-1]).first_line, "not", 1, (yyvsp[0].node)); }
#line 2142 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 53: /* expr: '-' expr  */
#line 234 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2148 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 54: /* expr: '+' expr  */
#line 235 "picoruby-ppism/src/perl_lrama.y"
                          { (yyval.node) = (yyvsp[0].node); }
#line 2154 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 55: /* expr: expr MULOP expr  */
#line 236 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = nd(p, (yylsp[-1]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2160 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 56: /* expr: expr '+' expr  */
#line 237 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = nd(p, (yylsp[-1]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2166 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 57: /* expr: expr '-' expr  */
#line 238 "picoruby-ppism/src/perl_lrama.y"
                  { (yyval.node) = nd(p, (yylsp[-1]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2172 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 58: /* expr: expr CONCAT expr  */
#line 239 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-1]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2178 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 59: /* expr: expr RELOP expr  */
#line 240 "picoruby-ppism/src/perl_lrama.y"
                    { (yyval.node) = nd(p, (yylsp[-1]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2184 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 60: /* expr: expr EQOP expr  */
#line 241 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "binop", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2190 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 61: /* expr: expr ANDAND expr  */
#line 242 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-1]).first_line, "and", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2196 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 62: /* expr: expr OROR expr  */
#line 243 "picoruby-ppism/src/perl_lrama.y"
                   { (yyval.node) = nd(p, (yylsp[-1]).first_line, "or", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2202 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 63: /* expr: expr DOTDOT expr  */
#line 244 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-2]).first_line, "range", 2, (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2208 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 64: /* expr: expr '?' expr ':' expr  */
#line 245 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-4]).first_line, "cond", 3, (yyvsp[-4].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2214 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 65: /* expr: expr ASSIGN expr  */
#line 246 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = nd(p, (yylsp[-2]).first_line, "assign", 3, (yyvsp[-1].node), (yyvsp[-2].node), (yyvsp[0].node)); }
#line 2220 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 66: /* expr: LISTOP comma  */
#line 250 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-1]).first_line, "call", 2, (yyvsp[-1].node), list_items(p, (yyvsp[0].node))); }
#line 2226 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 67: /* expr: UNIOP expr  */
#line 251 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-1]).first_line, "call", 2, (yyvsp[-1].node), one(p, (yyvsp[0].node))); }
#line 2232 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 69: /* term: primary INC  */
#line 257 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = nd(p, (yylsp[-1]).first_line, "postfix", 2, (yyvsp[0].node), (yyvsp[-1].node)); }
#line 2238 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 70: /* term: primary DEC  */
#line 258 "picoruby-ppism/src/perl_lrama.y"
                { (yyval.node) = nd(p, (yylsp[-1]).first_line, "postfix", 2, (yyvsp[0].node), (yyvsp[-1].node)); }
#line 2244 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 71: /* term: INC term  */
#line 259 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2250 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 72: /* term: DEC term  */
#line 260 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "unop", 2, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2256 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 73: /* primary: NUM  */
#line 264 "picoruby-ppism/src/perl_lrama.y"
        { (yyval.node) = nd(p, (yylsp[0]).first_line, "num", 1, (yyvsp[0].node)); }
#line 2262 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 74: /* primary: STR  */
#line 265 "picoruby-ppism/src/perl_lrama.y"
        { (yyval.node) = nd(p, (yylsp[0]).first_line, "str", 1, (yyvsp[0].node)); }
#line 2268 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 76: /* primary: SCALAR  */
#line 267 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "sv", 1, (yyvsp[0].node)); }
#line 2274 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 77: /* primary: SCALAR '[' lowexpr ']'  */
#line 268 "picoruby-ppism/src/perl_lrama.y"
                           { (yyval.node) = nd(p, (yylsp[-3]).first_line, "elem", 2, (yyvsp[-3].node), (yyvsp[-1].node)); }
#line 2280 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 78: /* primary: ARRAY  */
#line 269 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "av", 1, (yyvsp[0].node)); }
#line 2286 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 79: /* primary: ARYLEN  */
#line 270 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "arylen", 1, (yyvsp[0].node)); }
#line 2292 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 80: /* primary: QW  */
#line 271 "picoruby-ppism/src/perl_lrama.y"
       { (yyval.node) = qw_list(p, (yyvsp[0].node), (yylsp[0]).first_line); }
#line 2298 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 81: /* primary: '(' ')'  */
#line 272 "picoruby-ppism/src/perl_lrama.y"
            { (yyval.node) = nd(p, (yylsp[-1]).first_line, "list", 1, ary(p)); }
#line 2304 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 82: /* primary: '(' lowexpr ')'  */
#line 274 "picoruby-ppism/src/perl_lrama.y"
      {
        /* Parens make a list only when Perl would see one: see parse_paren. */
        if (is(p, (yyvsp[-1].node), "range")) (yyval.node) = nd(p, (yylsp[-2]).first_line, "list", 1, one(p, (yyvsp[-1].node)));
        else (yyval.node) = (yyvsp[-1].node);
      }
#line 2314 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 83: /* primary: FUNC '(' ')'  */
#line 279 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = nd(p, (yylsp[-2]).first_line, "call", 2, (yyvsp[-2].node), ary(p)); }
#line 2320 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 84: /* primary: FUNC '(' lowexpr ')'  */
#line 280 "picoruby-ppism/src/perl_lrama.y"
                         { (yyval.node) = nd(p, (yylsp[-3]).first_line, "call", 2, (yyvsp[-3].node), list_items(p, (yyvsp[-1].node))); }
#line 2326 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 85: /* primary: WORD0  */
#line 281 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "call", 2, (yyvsp[0].node), ary(p)); }
#line 2332 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 86: /* primary: MY myvar  */
#line 282 "picoruby-ppism/src/perl_lrama.y"
             { (yyval.node) = nd(p, (yylsp[-1]).first_line, "my", 1, one(p, (yyvsp[0].node))); }
#line 2338 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 87: /* primary: MY '(' myvars ')'  */
#line 283 "picoruby-ppism/src/perl_lrama.y"
                      { (yyval.node) = nd(p, (yylsp[-3]).first_line, "mylist", 1, (yyvsp[-1].node)); }
#line 2344 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 88: /* myvar: SCALAR  */
#line 287 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = nd(p, (yylsp[0]).first_line, "sv", 1, (yyvsp[0].node)); }
#line 2350 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 89: /* myvar: ARRAY  */
#line 288 "picoruby-ppism/src/perl_lrama.y"
          { (yyval.node) = nd(p, (yylsp[0]).first_line, "av", 1, (yyvsp[0].node)); }
#line 2356 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 90: /* myvar: HASH  */
#line 289 "picoruby-ppism/src/perl_lrama.y"
         { (yyval.node) = nd(p, (yylsp[0]).first_line, "hv", 1, (yyvsp[0].node)); }
#line 2362 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 91: /* myvars: %empty  */
#line 294 "picoruby-ppism/src/perl_lrama.y"
           { (yyval.node) = ary(p); }
#line 2368 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 92: /* myvars: myvars myvar  */
#line 295 "picoruby-ppism/src/perl_lrama.y"
                 { (yyval.node) = push(p, (yyvsp[-1].node), (yyvsp[0].node)); }
#line 2374 "picoruby-ppism/src/perl_lrama.c"
    break;

  case 93: /* myvars: myvars myvar ','  */
#line 296 "picoruby-ppism/src/perl_lrama.y"
                     { (yyval.node) = push(p, (yyvsp[-2].node), (yyvsp[-1].node)); }
#line 2380 "picoruby-ppism/src/perl_lrama.c"
    break;


#line 2384 "picoruby-ppism/src/perl_lrama.c"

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

#line 299 "picoruby-ppism/src/perl_lrama.y"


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

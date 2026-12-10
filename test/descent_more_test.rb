require_relative "test_helper"

# Tree shapes for the Perl added after M0. Like the other descent tests,
# these are the contract the racc and lrama grammars follow.
class DescentMoreTest < Minitest::Test
  def stmts(src)
    result = Ppism.parse(src)
    assert result.success?, result.errors.map(&:message).join(", ")
    result.value[1]
  end

  def stmt(src) = stmts(src)[0]
  def n(v) = [:num, v, 1]
  def s(v) = [:str, v, 1]
  def sv(name) = [:sv, name, 1]
  def av(name) = [:av, name, 1]
  def hv(name) = [:hv, name, 1]
  def blk(*st) = [:block, st, 1]

  # ---- pragmas ---------------------------------------------------------------

  def test_use_and_no_integer_are_kept_as_pragmas
    assert_equal [[:pragma, "integer", true, 1], [:pragma, "integer", false, 1]], stmts("use integer; no integer;")
  end

  def test_other_use_statements_leave_nothing
    assert_equal [], stmts("use strict; use warnings; no warnings 'once';")
  end

  # ---- hashes and slices ---------------------------------------------------

  def test_my_hash_and_whole_hash
    assert_equal [:assign, "=", [:my, [hv("h")], 1], [:list, [s("a"), n(1)], 1], 1], stmt("my %h = (a => 1)")
  end

  def test_hash_element_with_bareword_and_expression_keys
    assert_equal [:list, [[:helem, "h", s("k"), 1], [:helem, "h", sv("x"), 1]], 1], stmt("$h{k}, $h{$x}")
  end

  def test_fat_comma_quotes_the_word_before_it
    assert_equal [:list, [s("key"), n(1)], 1], stmt("key => 1")
  end

  def test_array_and_hash_slices
    assert_equal [:list, [[:slice, "a", [:list, [n(1), n(2)], 1], 1], [:hslice, "h", [:list, [s("a"), s("b")], 1], 1]], 1],
                 stmt("@a[1, 2], @h{qw(a b)}")
  end

  def test_list_slice
    assert_equal [:lslice, [:list, [n(1), n(2)], 1], [:list, [n(0)], 1], 1], stmt("(1, 2)[0]")
  end

  def test_parenthesized_single_item_before_x_is_a_list
    assert_equal [:binop, "x", [:list, [s("a")], 1], n(3), 1], stmt("('a') x 3")
  end

  # ---- references ----------------------------------------------------------

  def test_anonymous_array_and_hash
    assert_equal [:list, [[:anon_array, [n(1), n(2)], 1], [:anon_hash, [s("a"), n(1)], 1]], 1], stmt("[1, 2], {a => 1}")
  end

  def test_backslash_references
    assert_equal [:list, [[:ref, sv("x"), 1], [:ref, av("a"), 1], [:ref, hv("h"), 1], [:ref, [:funcref, "f", 1], 1]], 1],
                 stmt('\$x, \@a, \%h, \&f')
  end

  def test_arrow_subscripts_and_implicit_arrows
    assert_equal [:hindex, [:index, [:index, sv("r"), n(0), 1], n(1), 1], s("k"), 1], stmt("$r->[0][1]{k}")
  end

  def test_implicit_arrow_after_an_element
    assert_equal [:index, [:elem, "m", n(1), 1], n(0), 1], stmt("$m[1][0]")
  end

  def test_deref_forms
    assert_equal [:list, [[:deref, "@", sv("r"), 1], [:deref, "@", sv("r"), 1], [:deref, "%", sv("h"), 1],
                          [:deref, "$", sv("r"), 1], [:deref, "$#", sv("r"), 1], [:deref, "@", sv("r"), 1]], 1],
                 stmt('@$r, @{$r}, %$h, $$r, $#{$r}, $r->@*')
  end

  def test_code_refs
    assert_equal [:list, [[:call_ref, sv("f"), [n(1)], 1], [:call_ref, sv("f"), [], 1], [:call_ref, sv("f"), [n(2)], 1]], 1],
                 stmt("$f->(1), &$f(), &{$f}(2)")
  end

  def test_anonymous_sub
    assert_equal [:assign, "=", [:my, [sv("f")], 1], [:anon_sub, blk(n(1)), 1], 1], stmt("my $f = sub { 1 }")
  end

  def test_ampersand_call
    assert_equal [:call, "hi", [], 1], stmt("&hi()")
  end

  # ---- OO --------------------------------------------------------------------

  def test_method_calls
    assert_equal [:method, [:method, s("Foo"), "new", [n(1)], 1], "run", [], 1], stmt("Foo->new(1)->run")
  end

  def test_package_and_qualified_call
    assert_equal [[:package, "Foo", 1], [:call, "Foo::bar", [], 1]], stmts("package Foo; Foo::bar()")
  end

  # ---- blocks ------------------------------------------------------------------

  def test_bare_do_and_eval_blocks
    assert_equal [[:bare_block, blk(n(1)), 1], [:do_block, blk(n(2)), 1], [:eval_block, blk(n(3)), 1]],
                 stmts("{ 1 } do { 2 }; eval { 3 };")
  end

  def test_do_while_and_do_until
    assert_equal [[:do_while, blk(n(1)), sv("a"), 1], [:do_while, blk(n(2)), [:not, sv("b"), 1], 1]],
                 stmts("do { 1 } while ($a); do { 2 } until $b;")
  end

  def test_map_grep_sort_with_blocks_and_expressions
    assert_equal [:list, [[:call, "map", [[:block_fn, blk(sv("_")), 1], av("a")], 1]], 1][1][0],
                 stmt("map { $_ } @a")
    assert_equal [:call, "grep", [[:block_fn, blk([:match, s("x"), "", 1]), 1], av("a")], 1], stmt("grep /x/, @a")
    assert_equal [:call, "sort", [[:funcref, "byn", 1], av("a")], 1], stmt("sort byn @a")
  end

  def test_labels_and_loop_control_with_labels
    assert_equal [:label, "OUTER", [:while, n(1), blk([:next, "OUTER", 1]), 1], 1], stmt("OUTER: while (1) { next OUTER }")
  end

  def test_our_local_state
    assert_equal [[:our, [sv("x")], 1], [:assign, "=", [:local, [sv("y")], 1], n(1), 1], [:state, [sv("z")], 1]],
                 stmts("our $x; local $y = 1; state $z;")
  end

  def test_foreach_our_keeps_the_global
    assert_equal [:foreach, [:our, [sv("x")], 1], n(1), blk, 1], stmt("for our $x (1) { }")
    assert_equal [:foreach, [:my, [sv("x")], 1], n(1), blk, 1], stmt("for state $x (1) { }")
  end

  def test_prototype_with_special_variable_lookalikes_is_dropped
    assert_equal [:sub, "f", blk(n(1)), 1], stmt("sub f($;$) { 1 }")
    assert_equal [:sub, "g", blk(n(1)), 1], stmt("sub g(\\@;$$) { 1 }")
  end

  def test_signature_becomes_unpacking_statements
    assert_equal [:sub, "f", blk([:assign, "=", [:mylist, [sv("x"), sv("y")], 1], av("_"), 1],
                                 [:if, [[[:binop, "<", av("_"), n(2), 1], blk([:assign, "=", sv("y"), n(2), 1])]], nil, 1],
                                 sv("x")), 1],
                 stmt("sub f ($x, $y = 2) { $x }")
  end

  def test_try_catch
    assert_equal [:try, blk(n(1)), sv("e"), blk(n(2)), 1], stmt("try { 1 } catch ($e) { 2 }")
  end

  def test_yada
    assert_equal [:yada, 1], stmt("...")
  end

  def test_foreach_with_two_variables
    assert_equal [:foreach, [:mylist, [sv("k"), sv("v")], 1], av("a"), blk(n(1)), 1], stmt("foreach my ($k, $v) (@a) { 1 }")
  end

  # ---- operators ---------------------------------------------------------------

  def test_binding_match_subst_trans
    assert_equal [[:bind, "=~", sv("s"), [:match, s("a"), "i", 1], 1],
                  [:bind, "!~", sv("s"), [:subst, s("a"), s("b"), "g", 1], 1],
                  [:bind, "=~", sv("s"), [:trans, "a-z", "A-Z", "", 1], 1]],
                 stmts("$s =~ /a/i; $s !~ s/a/b/g; $s =~ tr/a-z/A-Z/;")
  end

  def test_regex_interpolates_variables_and_keeps_backslashes
    assert_equal [:match, [:interp, [s("^\\d"), sv("x")], 1], "", 1], stmt('/^\d$x/')
  end

  def test_subst_with_e_flag_parses_the_replacement_as_code
    assert_equal [:subst, s("(\\d)"), [:code, [:binop, "*", sv("1"), n(2), 1], 1], "e", 1], stmt('s/(\d)/$1*2/e')
  end

  def test_bitwise_shift_and_defined_or_precedence
    assert_equal [:or_d, sv("a"), [:binop, "|", sv("b"), [:binop, "&", [:binop, "<<", sv("c"), n(1), 1], n(3), 1], 1], 1],
                 stmt("$a // $b | $c << 1 & 3")
  end

  def test_unary_bitwise_not
    assert_equal [:unop, "~", n(0), 1], stmt("~0")
  end

  def test_string_repeat_assignment_and_bitwise_assignments
    assert_equal [[:assign, "x=", sv("s"), n(2), 1], [:assign, "|=", sv("b"), n(1), 1], [:assign, "//=", sv("u"), n(7), 1]],
                 stmts("$s x= 2; $b |= 1; $u //= 7;")
  end

  def test_readline_and_filehandle_print
    assert_equal [[:assign, "=", [:my, [sv("l")], 1], [:readline, "STDIN", 1], 1],
                  [:call, "print", [[:fh, "STDERR", 1], s("x")], 1],
                  [:call, "print", [[:fh, sv("fh"), 1], s("y")], 1]],
                 stmts('my $l = <STDIN>; print STDERR "x"; print $fh "y";')
  end

  def test_qr_and_isa
    assert_equal [:list, [[:qr, s("a"), "i", 1], [:binop, "isa", sv("o"), s("Foo"), 1]], 1], stmt("qr/a/i, $o isa Foo")
  end

  def test_three_dot_range
    assert_equal [:range, n(1), n(3), 1], stmt("1 ... 3")
  end
end

class DescentModernTest < Minitest::Test
  def stmts(src)
    result = Ppism.parse(src)
    assert result.success?, result.errors.map(&:message).join(", ")
    result.value[1]
  end

  def stmt(src) = stmts(src)[0]
  def n(v) = [:num, v, 1]
  def s(v) = [:str, v, 1]
  def sv(name) = [:sv, name, 1]
  def blk(*st) = [:block, st, 1]

  def test_defer
    assert_equal [:defer, blk(n(1)), 1], stmt("defer { 1 }")
  end

  def test_logical_xor_is_at_the_oror_level
    assert_equal [:binop, "^^", sv("a"), [:and, sv("b"), sv("c"), 1], 1], stmt("$a ^^ $b && $c")
  end

  def test_lexical_sub_is_a_sub
    assert_equal [:sub, "f", blk(n(1)), 1], stmt("my sub f { 1 }")
  end

  def test_sort_subname_with_parenthesized_list
    assert_equal [:call, "sort", [[:funcref, "byn", 1], n(3), n(1)], 1], stmt("sort byn (3, 1)")
  end

  def test_bareword_before_comma_is_a_call_without_arguments
    assert_equal [:call, "print", [[:call, "true", [], 1], s("|")], 1], stmt('print true, "|"')
  end

  def test_postfix_deref_slices
    assert_equal [:list, [[:aslice_ref, sv("r"), [:list, [n(0), n(2)], 1], 1], [:hslice_ref, sv("h"), [:list, [s("a")], 1], 1]], 1],
                 stmt("$r->@[0, 2], $h->@{'a'}")
  end

  def test_key_value_slices
    assert_equal [:list, [[:kvslice, "h", [:list, [s("a")], 1], 1], [:kvslice_index, "a", [:list, [n(0)], 1], 1]], 1],
                 stmt("%h{'a'}, %a[0]")
  end

  def test_current_sub
    assert_equal [:call_ref, [:call, "__SUB__", [], 1], [n(1)], 1], stmt("__SUB__->(1)")
  end

  def test_class_with_fields_and_methods
    assert_equal [:class, "P", blk([:field, sv("x"), ["param", "reader"], n(0), 1],
                                   [:method_def, "get", blk(sv("x")), 1],
                                   [:adjust, blk(n(1)), 1]), 1],
                 stmt("class P { field $x :param :reader = 0; method get { $x } ADJUST { 1 } }")
  end

  def test_statement_form_class
    assert_equal [[:class, "P", blk([:field, sv("y"), [], nil, 1]), 1]], stmts("class P; field $y;")
  end
end

class DescentReviewTest < Minitest::Test
  def stmt(src)
    result = Ppism.parse(src)
    assert result.success?, result.errors.map(&:message).join(", ")
    result.value[1][0]
  end

  def test_not_after_assignment_is_the_not_operator
    assert_equal [:assign, "=", [:sv, "x", 1], [:not, [:num, 1, 1], 1], 1], stmt("$x = not 1")
  end

  def test_map_without_arguments_is_a_parse_error
    refute Ppism.parse("map;").success?
  end

  def test_braced_names_after_sigils_are_plain_variables
    assert_equal [:list, [[:av, "a", 1], [:hv, "h", 1], [:arylen, "a", 1]], 1], stmt('@{a}, %{h}, $#{a}')
  end
end

class DescentReview2Test < Minitest::Test
  def stmt(src)
    result = Ppism.parse(src)
    assert result.success?, result.errors.map(&:message).join(", ")
    result.value[1][0]
  end

  def test_unclosed_signature_is_a_parse_error
    refute Ppism.parse("sub (;").success?
    refute Ppism.parse("sub f ($x").success?
  end

  def test_hash_slice_bareword_key_is_a_string
    assert_equal [:hslice, "h", [:list, [[:str, "word", 1]], 1], 1], stmt("@h{word}")
  end

  def test_return_and_loop_control_inside_expressions
    assert_equal [:or, [:sv, "x", 1], [:return, [:num, 0, 1], 1], 1], stmt("$x or return 0")
    assert_equal [:and, [:sv, "x", 1], [:last, 1], 1], stmt("$x and last")
  end
end

class InterpolationQuoteTest < Minitest::Test
  # picoruby-regexp has no \Q...\E, so the quoting happens in the tree.
  def test_q_in_a_pattern_becomes_quotemeta
    assert_equal [:interp, [[:str, "^", 1], [:call, "quotemeta", [[:sv, "x", 1]], 1]], 1],
                 Ppism::Interpolation.parse('^\Q$x\E', 1, regex: true)
  end
end

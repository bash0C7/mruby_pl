require_relative "test_helper"

# Small programs where Perl's semantics differ from Ruby's. Each one is run
# through /usr/bin/perl and through ppism, and the outputs must match.
class SemanticsTest < Minitest::Test
  def assert_like_perl(src)
    expected, err, status = Open3.capture3("/usr/bin/perl", "-e", src)
    raise "perl failed: #{err}" unless status.success?
    out, = capture_io { Ppism.run(src) }
    assert_equal expected, out, "for: #{src}"
  end

  # C1: a sub's list in list and scalar context
  def test_sub_returning_a_list_into_my_list
    assert_like_perl('sub pair { return (3, 4); } my ($q, $r) = pair(); print "$q $r\n";')
  end

  def test_sub_returning_an_array_into_an_array
    assert_like_perl('sub nums { my @x = (1, 2, 3); return @x; } my @r = nums(); print "@r ", scalar(@r), "\n";')
  end

  def test_sub_list_flattens_inside_a_list
    assert_like_perl('sub nums { return (1, 2); } my @a = (0, nums(), 9); print "@a\n";')
  end

  def test_foreach_over_a_sub_list
    assert_like_perl('sub nums { return (1, 2); } foreach my $v (nums()) { print "v=$v\n"; }')
  end

  def test_sub_array_in_scalar_context_is_its_size
    assert_like_perl('sub nums { my @x = (5, 6, 7); return @x; } my $n = nums(); print "$n\n";')
  end

  def test_sub_list_literal_in_scalar_context_is_its_last_element
    assert_like_perl('sub nums { return (5, 6, 7); } my $n = nums(); print "$n\n";')
  end

  def test_bare_return_is_an_empty_list
    assert_like_perl('sub none { return; } my @a = none(); print scalar(@a), "\n";')
  end

  def test_print_of_a_sub_list
    assert_like_perl('sub nums { return (1, 2); } print nums(), "\n";')
  end

  # C2: array assignment copies
  def test_array_assignment_copies
    assert_like_perl('my @a = (1, 2, 3); my @b = @a; push @b, 4; print "@a | @b\n";')
    assert_like_perl('my @a = (1, 2, 3); my @c = (@a); push @c, 4; print "@a | @c\n";')
  end

  def test_args_copy_in_sub
    assert_like_perl('sub f { my @x = @_; push @x, 9; return scalar(@_); } print f(1, 2), "\n";')
  end

  # I1
  def test_list_assignment_with_trailing_array
    assert_like_perl('my @a = (1, 2, 3); my ($first, @rest) = @a; print "$first | @rest\n";')
  end

  # I2
  def test_foreach_variable_aliases_array_elements
    assert_like_perl('my @a = (1, 2, 3); for my $x (@a) { $x = $x * 2; } print "@a\n";')
    assert_like_perl('my @a = (1, 2, 3); for my $x (@a) { next if $x == 2; $x++; } print "@a\n";')
  end

  # I3
  def test_integer_overflow_becomes_a_float
    assert_like_perl('sub fact { my $n = shift; return $n <= 1 ? 1 : $n * fact($n - 1); } print fact(25), "\n";')
    assert_like_perl('print 2**52, "\n"; print 4294967296 * 4294967296, "\n"; print 2**10, "\n";')
    assert_like_perl('my $x = 9223372036854775807; $x = $x + 1; print "$x\n";')
  end

  def test_redo_restarts_the_body_without_the_next_element_or_condition
    assert_like_perl('my $n = 0; for my $i (1 .. 2) { $n++; redo if $n == 1; print "$i" } print " $n\n";')
    assert_like_perl('my ($j,$k)=(0,0); while ($j < 2) { $j++; $k++; redo if $k == 1; print $j } print " $k\n";')
    assert_like_perl('my $t=0; for (my $c=0; $c<2; $c++) { $t++; redo if $t==2; print $c } print " $t\n";')
    assert_like_perl('my @a=(1,2); my $r=0; for my $x (@a) { $x *= 10; $r++; redo if $r==1; } print "@a\n";')
    assert_like_perl('my $m=0; L: for my $i (1..2) { $m++; redo L if $m==1; print $i } print " $m\n";')
  end

  def test_redo_of_an_outer_loop_is_reported
    e = assert_raises(Ppism::ParseError) { Ppism.to_ruby('OUTER: for my $i (1..2) { for my $j (1..2) { redo OUTER } }') }
    assert_includes e.message, "redo OUTER"
  end

  def test_writing_to_elements_of_at_underscore_changes_the_callers_variables
    assert_like_perl('sub inc { $_[0]++ } my $v = 1; my $n = inc($v) + 10; print "$v $n\n";')
    assert_like_perl('sub sw { my $t = $_[0]; $_[0] = $_[1]; $_[1] = $t; return } my ($p, $q) = (1, 2); sw($p, $q); print "$p $q\n";')
    assert_like_perl('sub tr2 { $_[1] =~ s/a/A/g; 1 } my $s = "banana"; tr2(0, $s); print "$s\n";')
    assert_like_perl('sub dbl { for (@_) { $_ *= 2 } } my @a = (1, 2); my $w = 5; dbl(@a, $w); print "@a $w\n";')
    assert_like_perl('package P; sub up { $_[1] = uc $_[1] } package main; my $s = "x"; P->up($s); print "$s\n";')
    assert_like_perl('package P; sub up { $_[0] = uc $_[0] } package main; my $s = "x"; P::up($s); print "$s\n";')
  end

  def test_foreach_over_a_global_localizes_it_for_the_subs_called
    assert_like_perl('our $x = 9; sub show { print $x } for our $x (1..2) { show() } print "|$x|\n"; for $x (3..4) { show() } print "|$x|\n";')
    assert_like_perl('our @a = (1, 2); for our $y (@a) { $y *= 10 } print "@a\n"; my $z = 5; for $z (1..2) { } print "$z\n";')
  end

  def test_use_integer_truncates_arithmetic_until_the_end_of_the_block
    assert_like_perl('use integer; print 7 / 2, " ", -7 / 2, " ", -7 % 2, " ", 3.7 + 1.2, " ", 2.5 * 2.5, "\n"; { no integer; print 7 / 2, "\n"; } print 7/2, "\n"; my $x = 10; $x /= 3; print "$x\n"; sub f { 9 / 2 } print f(), "\n";')
    assert_like_perl('{ use integer; print 7 / 2, "\n"; } print 7 / 2, "\n";')
  end

  def test_integers_that_outgrow_64_bits_become_floats_as_in_perl
    assert_like_perl('my $x = 1; my $i = 0; while ($i < 70) { $x = $x + $x; $i++; } print "$x\n";')
    assert_like_perl('sub dbl { my $v = shift; return $v + $v } my $d = 1; $d = dbl($d) for 1..66; print "$d\n";')
    assert_like_perl('my ($a, $b) = (0, 1); for (1..100) { ($a, $b) = ($b, $a + $b) } print "$a\n";')
    assert_like_perl('my $s = 0; $s += 4611686018427387904 for 1..3; print "$s\n";')
  end

  # I4
  def test_printf_uses_perl_conversions
    assert_like_perl('printf("%s|%d|%5.2f|%x\n", 0.1 + 0.2, "42abc", 3.14159, 255);')
  end

  # I5
  def test_undef
    assert_like_perl('my $x = undef; print defined($x) ? "def" : "undef", "\n";')
    assert_like_perl('my @m = (1, undef, 3); print scalar(@m), "\n";')
    assert_like_perl('my $y = 1; undef $y; print defined($y) ? "def" : "undef", "\n";')
  end

  # I6: no strict, undeclared variables spring into existence
  def test_undeclared_array_in_string_is_empty
    assert_like_perl('print "a@b\n";')
  end

  def test_undeclared_array_and_scalar_autovivify
    assert_like_perl('push @list, 1; $arr[2] = 5; print scalar(@list), " ", scalar(@arr), "\n";')
    assert_like_perl('sub inc { $count += 1 } inc(); inc(); print "$count\n";')
  end

  # return of a method call (or a code ref call) gives the callee's value to
  # the caller's context, as return of a sub call does.
  def test_return_of_a_method_call_in_scalar_context
    assert_like_perl('package O; sub new { bless {}, shift } sub one { return "pear" } sub first { my ($s) = @_; return $s->one } package main; my $o = O->new; my $k = $o->first; print "$k\n";')
  end

  def test_return_of_a_method_call_in_list_context
    assert_like_perl('package O; sub new { bless {}, shift } sub two { return (1, 2) } sub both { my ($s) = @_; return $s->two } package main; my @a = O->new->both; my $n = O->new->both; print "@a $n\n";')
  end

  def test_return_of_a_code_ref_call_in_scalar_context
    assert_like_perl('my $f = sub { return "x" }; sub g { return $f->() } my $v = g(); print "$v\n";')
  end

  # use parent -norequire, "Base": the double-quoted name has nothing to
  # interpolate, so it names the parent as a single-quoted one does.
  PARENT_DQ = 'package Base { sub new { my ($c, %a) = @_; return bless {%a}, $c } sub hi { my ($s) = @_; return "hi " . $s->{n} } } ' \
              'package Kid { use parent -norequire, "Base"; } package main; print Kid->new(n => 7)->hi, "\n";'

  def test_use_parent_with_a_double_quoted_name_in_every_parser
    expected, = Open3.capture2("/usr/bin/perl", "-e", PARENT_DQ)
    Ppism.available_parsers.each do |parser|
      assert_equal expected, Ppism.capture(PARENT_DQ, parser: parser), parser.to_s
    end
    out, status = run_mruby_code("print Ppism.capture(#{PARENT_DQ.inspect}, parser: :lrama)")
    assert status.success?, out
    assert_equal expected, out
  end

  # Perl defines subs and runs use parent before the program starts, so a
  # package block placed after the code that uses it still works.
  def test_package_block_after_its_use
    assert_like_perl('print Kid->new->hi, "\n"; package Base { sub new { return bless {}, shift } sub hi { return "hi" } } package Kid { use parent -norequire, "Base"; }')
  end

  def test_package_block_statements_still_run_in_place
    assert_like_perl('print "a\n"; package P { print "b\n"; sub f { return "f" } } print "c ", P::f(), "\n";')
  end

  # SUPER:: starts from the parent of the package the method is in, not of
  # the object's class: a two-level chain of SUPER calls must not loop.
  def test_super_is_relative_to_the_current_package
    assert_like_perl('package A { sub new { my ($c) = @_; my $s = bless {}, $c; $s->init; return $s } sub init { $_[0]{log} .= "A" } } ' \
                     'package B { use parent -norequire, "A"; sub init { my ($s) = @_; $s->SUPER::init; $s->{log} .= "B" } } ' \
                     'package C { use parent -norequire, "B"; sub init { my ($s) = @_; $s->SUPER::init; $s->{log} .= "C" } } ' \
                     'package main; print C->new->{log}, "\n";')
  end
end

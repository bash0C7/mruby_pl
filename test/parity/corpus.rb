# Inputs every parser strategy must turn into the same tree as :descent.
# Plain Ruby without require, so test/parity_test.rb (CRuby) and
# test/mruby/parity.rb (host mruby, where the Lrama strategy lives) share it.
PARITY_SOURCES = [
  # prototypes are dropped, even where they look like special variables
  "sub f($;$) { 1 } sub g(\\@;$$) { 2 }",
  "for our $x (1) { } for state $y (2) { } for my $z (3) { } for $w (4) { }",
  # a list operator in a signature default takes the commas after it
  "sub h ($a, $b = join '-', 1, 2) { 1 } sub k ($a, $b = join('-', 1), $c = [map { $_ } 1, 2], $d) { 2 }",
  # expressions and precedence
  "1 + 2 * 3;", "2 ** 3 ** 2;", "-2 ** 2;", "$a . $b + 1;", "$a - $b - $c;",
  "$a == $b; $a != $b; $a <=> $b; $a < $b; $a > $b; $a <= $b; $a >= $b;",
  "$a eq $b; $a ne $b; $a lt $b; $a gt $b; $a le $b; $a ge $b; $a cmp $b;",
  "\"-\" x 3;", "$a % 2 == 0;",
  "$a = $b = 1;", "$a += 1; $a -= 1; $a *= 2; $a /= 2; $a .= \"x\"; $a %= 3; $a **= 2; $a ||= 1; $a &&= 2;",
  "undef; my $x = undef; undef $x; (1, undef, 3); defined(undef);", "$a = 1 or $b = 2;", "$a and $b or not $c;", "$a xor $b;", "$a && ($b || $c);", "!$a || !!$b;",
  "$a ? 1 : 2;", "$a ? $b ? 1 : 2 : 3;",
  "++$i; --$i; $i++; $i--;", "-$a; +$a;",
  "(1..3);", "(1, 2, 3);", "();", "(1 + 2) * 3;", "qw(a b c);",
  "$a[0]; $a[-1]; $a[$i + 1]; $#a; @a; @_; $_;",
  "foo(); foo(1); foo(1, 2); foo 1, 2; foo;",
  "push @a, 1, 2; unshift @a, 0; print 1, 2; print; say \"x\";",
  "shift; shift @a; pop @a; scalar(@a); scalar @a; length $s > 3;",
  "join(\",\", @a); join \",\", sort @a; reverse @a;",
  "my $x; my $x = 1; my ($a, $b) = @_; my @a = (1, 2); my ($x) = @_;",
  "1.5; 1_000; 0;", "'single $x\\n';",
  # strings
  "\"plain\";", "\"a $x b\\n\";", "\"$xyz\";", "\"${x}y $a[0]\";", "\"@a\";", "\"a@ b\";", "\"a@b.c\";",
  "\"\\$x \\@a \\\\ \\\" \\t\";", "\"\";", "\"$a[$i]\";",
  # statements
  "if ($a) { 1; } elsif ($b) { 2; } elsif ($c) { 3; } else { 4; }", "if ($a) { 1 }",
  "unless ($a) { 1; } else { 2; }", "while ($a) { 1; }", "until ($a) { 1; }",
  "print \"x\" if $a; print \"y\" unless $b; $i++ while $i < 3; $i-- until $i == 0; print for 1..3;",
  "for (my $i = 0; $i < 3; $i++) { }", "for (;;) { last; }", "for ($i = 0; $i < 3; $i++) { next; }",
  "foreach my $x (@a) { } for my $x (1..3) { } for $x (@a) { } for (@a) { } foreach my $x (1, 2) { }",
  "sub add { return $_[0] + $_[1]; } sub f { return; } sub g { 1 } sub h { }",
  "while (1) { last; next; } return 1 if $x; last if $x; next unless $y;",
  "use strict; use warnings; use feature 'say'; no warnings; 1;",
  "1;\n2;\n\nif ($a)\n{\n  3;\n}\n",
  # corners where a grammar has to copy descent's choices
  "$a ? 1 : $b = 2;", "$a ? $b ? 1 : 2 : 3 ? 4 : 5;", "2 ** -1 ** 2; +$a ** 2; -$a ** 2 * 3;",
  "- shift @a + 1; shift - 1; foo -1; defined $x ? 1 : 2;", "shift, 1;",
  "$x = foo 1, 2; foo 1, - 2; foo 1, 2 or bar;", "not 1, 2; not $a and $b;",
  "foo((1,2)); foo(1,); (1,); 1,;", "foo x 3; x(1); foo(1) x 2; $i++ x 2;",
  "++$i++; print 1 if $a if $b; return 1, 2;",
  "$a or\n(\n1);", "$a and\n2;", "(\n$a) ** 2;", "(\n$x)++;", "(\n1..2);", "(\n1), 2;",
  # corners a generated grammar can miss: precedence, lists, words by position
  "$a ? $b : $c = 1;", "$a = $b ? 1 : 2;", "$a .. $b ? 1 : 2;", "2 ** -1 * 3;", "++$i++; $i++ x 2;",
  "shift @a ** 2; uc $a . $b; length $s == 3;", "foo 1, bar 2, 3; foo 1, ; (1,); $x = 1, 2;",
  "foo(1 or 2); foo((1, 2)); print qw(a b); not $a, $b;", "my () = @_; my ($a $b); my @a; my (%h);",
  "$a or\n$b; $a and\n$b; $a\n|| $b;", "1\n+\n2;", "$x = 1 if $a or $b; print for 1, 2;",
  "for my $x () { } sub if { 1 } if ($a) { } else { } foo;", "1; use strict", "foo x 3; foo eq 1;",
]

# Inputs every strategy must reject (the error lines may differ).
PARITY_ERRORS = [
  "(1 + 2;", "if (1) { 1;", "1 +;", "my 1;", "\"abc", "$a = ;", "foo(1,", "1 2;",
  "1 .. 2 .. 3;", "$i++ ++;", "for () { }", "$x->;", "$h{a;", "[1, 2;", "s/a/b", "@{$r;",
]

# Every coverage probe (test/coverage/probes/*.probes) that :descent
# accepts is a parity source too: the grammars follow descent into the
# Perl the probes exercise.
def parity_probe_sources(test_dir)
  dir = "#{test_dir}/coverage/probes"
  out = []
  Dir.entries(dir).sort.each do |name|
    next unless name.end_with?(".probes")
    text = File.open("#{dir}/#{name}") { |f| f.read }
    text.split("### ").drop(1).each do |chunk|
      header, body = chunk.split("\n", 2)
      body = body.split("--- code\n", 2)[1] if body.start_with?("--- expect\n")
      out << ["#{name}: #{header.split("|")[0].strip}", body]
    end
  end
  out.select { |_label, src| Ppism.parse(src).success? }
end

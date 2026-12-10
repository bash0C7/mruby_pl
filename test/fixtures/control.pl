use strict;
use warnings;

my $n = 7;
if ($n > 10) {
    print "big\n";
} elsif ($n > 5) {
    print "medium\n";
} else {
    print "small\n";
}
unless ($n == 0) {
    print "nonzero\n";
}
print "odd\n" if $n % 2;
print "not even\n" unless $n % 2 == 0;
my $t = $n > 5 ? "yes" : "no";
print "$t\n";
print "and\n" if $n > 1 && $n < 10;
print "or\n" if $n < 1 || $n > 5;
print "not\n" if !($n == 3);
my $z = 0;
my $d = $z || 42;
print "$d\n";
print "zero is false\n" unless 0;
print "empty is false\n" unless "";
print "string 0 is false\n" unless "0";
print "0.0 is true\n" if "0.0";

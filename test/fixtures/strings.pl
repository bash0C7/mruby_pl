use strict;
use warnings;

my $s = "foo";
$s .= "bar";
print $s, "\n";
print "-" x 10, "\n";
print 'single $s\n', "\n";
my @w = ("a", "b", "c");
print "words: @w\n";
print "first: $w[0], last: $w[-1]\n";
print join(",", @w), "\n";
print "eq\n" if "abc" eq "abc";
print "ne\n" if "abc" ne "abd";
print "lt\n" if "abc" lt "abd";
print "cmp=", "b" cmp "a", "\n";
print "tab\there\n";
print "braced ${s}!\n";

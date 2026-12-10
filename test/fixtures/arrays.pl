use strict;
use warnings;

my @a = (3, 1, 2);
push @a, 5;
unshift @a, 0;
print "size=", scalar(@a), "\n";
print "last index=$#a\n";
my $p = pop @a;
my $s = shift @a;
print "popped=$p shifted=$s\n";
print join(" ", @a), "\n";
print join(" ", sort @a), "\n";
print join(" ", reverse @a), "\n";
$a[1] = 9;
print "@a\n";
my @empty = ();
print "empty size=", scalar(@empty), "\n";

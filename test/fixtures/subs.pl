use strict;
use warnings;

sub add {
    my ($a, $b) = @_;
    return $a + $b;
}

sub greet {
    my $who = shift;
    return "hello, $who";
}

sub twice { return $_[0] * 2 }

print add(2, 3), "\n";
print greet("perl"), "\n";
print twice(21), "\n";
print add(twice(1), twice(2)), "\n";

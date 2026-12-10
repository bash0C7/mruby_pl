use strict;
use warnings;

sub pair { return (3, 4); }
sub nums { my @x = (5, 6, 7); return @x; }
sub none { return; }
sub fact {
    my $n = shift;
    return $n <= 1 ? 1 : $n * fact($n - 1);
}

my ($q, $r) = pair();
print "$q $r\n";
my @all = (0, pair(), 9);
print "@all\n";
my $count = nums();
my $last = pair();
print "count=$count last=$last\n";
my @empty = none();
print "empty=", scalar(@empty), "\n";
foreach my $v (nums()) { print "v=$v\n"; }

my @a = (1, 2, 3);
my @b = @a;
push @b, 4;
print "@a | @b\n";
my ($first, @rest) = @b;
print "$first | @rest\n";
for my $x (@a) { $x = $x * 10; }
print "@a\n";

print fact(10), " ", fact(25), "\n";
print 2 ** 52, "\n";
printf("%s|%d|%5.2f|%x\n", 0.1 + 0.2, "42", 3.14159, 255);
my $u = undef;
print defined($u) ? "def" : "undef", "\n";

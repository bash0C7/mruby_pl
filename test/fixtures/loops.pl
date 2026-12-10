use strict;
use warnings;

my $i = 0;
while ($i < 3) {
    print "while $i\n";
    $i++;
}
until ($i == 0) {
    $i--;
}
print "after until $i\n";
for (my $j = 0; $j < 5; $j++) {
    next if $j == 1;
    last if $j == 4;
    print "for $j\n";
}
foreach my $k (1..3) {
    print "foreach $k\n";
}
my @list = (10, 20, 30);
for my $v (@list) {
    print "v=$v\n";
}
my $sum = 0;
$sum += $_ for 1..10;
print "sum=$sum\n";

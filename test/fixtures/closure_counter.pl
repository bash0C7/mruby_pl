use strict;
use warnings;

my $count = 0;
sub inc { $count++ }
inc();
inc();
inc();
print "count=$count\n";

my $x = 1;
if (1) {
    my $x = 2;
    print "inner $x\n";
}
print "outer $x\n";

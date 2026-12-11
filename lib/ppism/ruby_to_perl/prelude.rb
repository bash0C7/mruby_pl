module Ppism
  module RubyToPerl
    # Perl helpers that keep Ruby's meaning where no Perl operator does.
    # Only the ones a program uses are appended, after the program. Each one
    # is subs and packages only, with no statement that must run first.
    module Prelude
      HEADER = "# --- helpers that keep Ruby's meaning ---"

      HELPERS = {
        # Float#to_s: the shortest digits that read back to the same double,
        # fixed notation from 1e-4 up to (not including) 1e15, exponent form
        # outside it.
        rb_fstr: <<~'PERL',
          sub rb_fstr {
              my ($x) = @_;
              return "NaN" if $x != $x;
              return $x > 0 ? "Infinity" : "-Infinity" if $x * 0 != 0;
              my $s;
              for my $p (0 .. 16) {
                  $s = sprintf("%.${p}e", $x);
                  last if $s == $x;
              }
              my ($sign, $int, $frac, $exp) = $s =~ /^(-?)(\d)\.?(\d*)e([-+]\d+)$/;
              my $digits = $int . $frac;
              $digits =~ s/0+$//;
              $digits = "0" if $digits eq "";
              my $point = $exp + 1;
              if ($point > 15 || $point < -3) {
                  my $rest = length($digits) > 1 ? substr($digits, 1) : "0";
                  return sprintf("%s%s.%se%s%02d", $sign, substr($digits, 0, 1), $rest, $exp < 0 ? "-" : "+", abs($exp));
              }
              return $sign . "0." . ("0" x -$point) . $digits if $point <= 0;
              return $sign . $digits . ("0" x ($point - length($digits))) . ".0" if $point >= length($digits);
              return $sign . substr($digits, 0, $point) . "." . substr($digits, $point);
          }
        PERL
        # Integer#/ rounds toward negative infinity; Perl's / gives a float.
        rb_idiv: <<~'PERL',
          sub rb_idiv {
              my ($x, $y) = @_;
              die "ZeroDivisionError: divided by 0\n" if $y == 0;
              my $q = do { use integer; $x / $y };
              $q-- if $q * $y != $x && (($x < 0) != ($y < 0));
              return $q;
          }
        PERL
        # String#inspect: double quotes, backslash escapes, \#{ kept literal.
        rb_qstr: <<~'PERL',
          sub rb_qstr {
              my ($s) = @_;
              my %esc = ("\n" => '\n', "\t" => '\t', "\r" => '\r', "\e" => '\e', "\f" => '\f',
                         "\x0b" => '\v', "\a" => '\a', "\b" => '\b', '"' => '\"', "\\" => '\\');
              $s =~ s/(["\\\n\t\r\e\f\x0b\a\b])/$esc{$1}/g;
              $s =~ s/#(?=[{\$\@])/\\#/g;
              $s =~ s/([\x00-\x1f])/sprintf("\\u%04X", ord($1))/ge;
              $s =~ s/\x7f/\\x7F/g;
              return "\"$s\"";
          }
        PERL
        # A Ruby Hash: a reference to a hash tied to RbHash, so keys, values
        # and each follow insertion order. Missing keys read as the default.
        rb_hash: <<~'PERL',
          sub rb_hash {
              tie my %h, 'RbHash';
              while (@_) {
                  my $k = shift;
                  $h{$k} = shift;
              }
              return \%h;
          }

          sub rb_hash_default {
              tie my %h, 'RbHash', $_[0];
              return \%h;
          }

          package RbHash;

          sub TIEHASH { my ($class, $default) = @_; return bless { keys => [], map => {}, default => $default }, $class }
          sub FETCH { my ($self, $k) = @_; return exists $self->{map}{$k} ? $self->{map}{$k} : $self->{default} }
          sub STORE {
              my ($self, $k, $v) = @_;
              push @{ $self->{keys} }, $k unless exists $self->{map}{$k};
              $self->{map}{$k} = $v;
          }
          sub EXISTS { my ($self, $k) = @_; return exists $self->{map}{$k} }
          sub DELETE {
              my ($self, $k) = @_;
              return undef unless exists $self->{map}{$k};
              @{ $self->{keys} } = grep { $_ ne $k } @{ $self->{keys} };
              return delete $self->{map}{$k};
          }
          sub CLEAR { my ($self) = @_; $self->{keys} = []; $self->{map} = {} }
          sub FIRSTKEY { my ($self) = @_; $self->{next} = 0; return $self->NEXTKEY }
          sub NEXTKEY { my ($self) = @_; my $i = $self->{next}++; return $i < @{ $self->{keys} } ? $self->{keys}[$i] : undef }
          sub SCALAR { my ($self) = @_; return scalar @{ $self->{keys} } }

          package main;
        PERL
        # String#to_i / #to_f: the number at the start, 0 when there is none.
        rb_to_i: <<~'PERL',
          sub rb_to_i {
              my ($s) = @_;
              return $s =~ /\A\s*([-+]?\d+)/ ? $1 + 0 : 0;
          }
        PERL
        rb_to_f: <<~'PERL',
          sub rb_to_f {
              my ($s) = @_;
              return $s =~ /\A\s*([-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)/ ? $1 + 0 : 0;
          }
        PERL
        # Float#round: halves go away from zero.
        rb_round: <<~'PERL',
          sub rb_round {
              my ($x) = @_;
              return $x < 0 ? -int(-$x + 0.5) : int($x + 0.5);
          }
        PERL
        # ljust / rjust / center with a pad string.
        rb_just: <<~'PERL',
          sub rb_just {
              my ($s, $width, $pad, $how) = @_;
              my $n = $width - length($s);
              return $s if $n <= 0;
              my $fill = sub { substr($pad x $_[0], 0, $_[0]) };
              return $s . $fill->($n) if $how eq "ljust";
              return $fill->($n) . $s if $how eq "rjust";
              my $left = int($n / 2);
              return $fill->($left) . $s . $fill->($n - $left);
          }
        PERL
        # puts adds a newline only when the string does not end with one.
        rb_line: <<~'PERL',
          sub rb_line {
              my ($s) = @_;
              return $s =~ /\n\z/ ? $s : "$s\n";
          }
        PERL
        # Ruby's exception classes. message is to_s, as in Ruby; an error
        # that dies uncaught shows its message and class.
        rb_exception: <<~'PERL',
          package StandardError {
              use overload '""' => sub { $_[0]->message . " (" . ref($_[0]) . ")\n" }, 'bool' => sub { 1 };

              sub new {
                  my ($class, @args) = @_;
                  my $self = bless {}, $class;
                  $self->initialize(@args);
                  return $self;
              }

              sub initialize { my ($self, $message) = @_; $self->{rb_message} = $message; return }
              sub to_s { my ($self) = @_; return defined($self->{rb_message}) ? $self->{rb_message} : ref($self) }
              sub message { my ($self) = @_; return $self->to_s }
          }
          package RuntimeError { use parent -norequire, "StandardError"; }
          package ArgumentError { use parent -norequire, "StandardError"; }
          package TypeError { use parent -norequire, "StandardError"; }
          package ZeroDivisionError { use parent -norequire, "StandardError"; }
          package IndexError { use parent -norequire, "StandardError"; }
          package KeyError { use parent -norequire, "IndexError"; }
          package RangeError { use parent -norequire, "StandardError"; }
          package NameError { use parent -norequire, "StandardError"; }
        PERL
        # The error eval caught, as an exception object: Perl's own string
        # errors ("ZeroDivisionError: divided by 0\n" from rb_idiv, or
        # anything else) become one.
        rb_error: <<~'PERL',
          sub rb_error {
              my ($e) = @_;
              return $e if ref($e) && eval { $e->isa("StandardError") };
              my $message = "$e";
              chomp $message;
              return ZeroDivisionError->new("divided by 0") if $message =~ /\AIllegal modulus zero/;
              return $1->new($2) if $message =~ /\A(\w+Error): (.*)\z/s && $1->isa("StandardError");
              return RuntimeError->new($message);
          }
        PERL
      }.freeze

      def self.render(names)
        names = names.uniq.map { |n| n == :rb_hash_default ? :rb_hash : n }
        names << :rb_exception if names.include?(:rb_error)
        names = names.uniq
        HEADER + "\n\n" + names.sort.map { |n| HELPERS.fetch(n) }.join("\n")
      end
    end
  end
end

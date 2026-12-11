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
        # puts adds a newline only when the string does not end with one.
        rb_line: <<~'PERL',
          sub rb_line {
              my ($s) = @_;
              return $s =~ /\n\z/ ? $s : "$s\n";
          }
        PERL
      }.freeze

      def self.render(names)
        HEADER + "\n\n" + names.uniq.sort.map { |n| HELPERS.fetch(n) }.join("\n")
      end
    end
  end
end

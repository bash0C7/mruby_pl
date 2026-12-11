require_relative "r2p/helper"

# Ruby -> Perl -> Ruby: the Perl that Ppism::RubyToPerl writes, run back
# through ppism, prints what the original Ruby prints. This is what the
# iPhone can check on its own (it has no perl). First the Perl that the
# converter relies on, each against /usr/bin/perl; then the whole trip.
class RoundtripR2PTest < Minitest::Test
  include R2PAssertions

  def assert_like_perl(src)
    expected, err, status = Open3.capture3("/usr/bin/perl", "-e", src)
    raise "perl failed: #{err}" unless status.success?
    assert_equal expected, Ppism.capture(src), "for: #{src}"
  end

  def test_list_util_called_by_its_full_name
    assert_like_perl('use List::Util (); my @a = (3, 4, 5); print List::Util::sum0(@a), " ", List::Util::max(@a), " ", List::Util::sum0(), "\n";')
  end

  TIED = <<~'PERL'
    package Ordered;
    sub TIEHASH { my ($class, $default) = @_; return bless { keys => [], map => {}, default => $default }, $class }
    sub FETCH { my ($self, $k) = @_; return exists $self->{map}{$k} ? $self->{map}{$k} : $self->{default} }
    sub STORE { my ($self, $k, $v) = @_; push @{ $self->{keys} }, $k unless exists $self->{map}{$k}; $self->{map}{$k} = $v }
    sub EXISTS { my ($self, $k) = @_; return exists $self->{map}{$k} }
    sub DELETE { my ($self, $k) = @_; @{ $self->{keys} } = grep { $_ ne $k } @{ $self->{keys} }; return delete $self->{map}{$k} }
    sub FIRSTKEY { my ($self) = @_; $self->{next} = 0; return $self->NEXTKEY }
    sub NEXTKEY { my ($self) = @_; my $i = $self->{next}++; return $i < @{ $self->{keys} } ? $self->{keys}[$i] : undef }
    sub SCALAR { my ($self) = @_; return scalar @{ $self->{keys} } }
    package main;
  PERL

  def test_a_tied_hash_keeps_the_order_its_class_gives
    assert_like_perl(TIED + <<~'PERL')
      tie my %h, 'Ordered', 0;
      $h{$_}++ for qw(pear apple pear fig);
      print join(",", map { "$_=$h{$_}" } keys %h), "\n";
      print exists $h{fig} ? "fig\n" : "no fig\n";
      delete $h{apple};
      print join(",", keys %h), " ", scalar(%h) ? "nonempty" : "empty", " missing=$h{kiwi}\n";
    PERL
  end

  def test_a_tied_hash_behind_a_reference
    assert_like_perl(TIED + <<~'PERL')
      sub ordered { tie my %h, 'Ordered'; return \%h }
      my $r = ordered();
      $r->{b} = 2; $r->{a} = 1;
      for my $k (keys %$r) { print "$k=$r->{$k}\n" }
    PERL
  end

  Dir[File.expand_path("r2p/fixtures/*.rb", __dir__)].sort.each do |path|
    define_method("test_round_trip_#{File.basename(path, ".rb")}") do
      src = File.read(path)
      assert_equal ruby_output(src), Ppism.capture(Ppism::RubyToPerl.convert(src))
    end
  end

  # The same trip on mruby (what the iPhone runs), all demos in one process.
  def test_round_trip_on_mruby
    paths = Dir[File.expand_path("r2p/fixtures/*.rb", __dir__)].sort
    srcs = paths.map { |path| File.read(path) }
    out, status = run_mruby_code(<<~RUBY)
      #{srcs.inspect}.each do |src|
        print Ppism::RubyToPerl.round_trip(Ppism::RubyToPerl.convert(src), Ppism::RubyToPerl::Sandbox.run(src)), "\n"
      end
    RUBY
    assert status.success?, out
    assert_equal ["round trip (Perl -> ppism -> Ruby): OK"] * srcs.size, out.lines.map(&:chomp), out
  end
end

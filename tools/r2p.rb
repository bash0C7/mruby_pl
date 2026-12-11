# Ruby -> Perl:
#   ruby tools/r2p.rb prog.rb              prints the Perl
#   ruby tools/r2p.rb --check prog.rb      runs ruby and perl, compares the outputs
#   ruby tools/r2p.rb --round-trip prog.pl Perl -> Ruby (ppism) -> Perl, compares with the original
require_relative "../lib/ppism/ruby_to_perl"
require "open3"
require "rbconfig"

PERL = "/usr/bin/perl"

def run_perl(src) = Open3.capture3(PERL, "-", stdin_data: src)

def compare(label_a, out_a, err_a, label_b, out_b, err_b)
  puts "--- #{label_a}", out_a, err_a
  puts "--- #{label_b}", out_b, err_b
  same = out_a == out_b && err_b.empty?
  puts(same ? "same output" : "DIFFERENT")
  exit(same ? 0 : 1)
end

mode = ARGV.delete("--check") ? :check : ARGV.delete("--round-trip") ? :round_trip : :print
path = ARGV[0] or abort "usage: ruby tools/r2p.rb [--check | --round-trip] FILE"
src = File.read(path)

if mode == :round_trip
  Dir[File.expand_path("../picoruby-ppism/mrblib/*.rb", __dir__)].sort.each { |f| load f }
  ruby = Ppism.to_ruby(src)
  perl = Ppism::RubyToPerl.convert(ruby)
  puts "--- Ruby (ppism)", ruby, "--- Perl again", perl
  compare("perl #{path}", *run_perl(src).first(2), "perl (round trip)", *run_perl(perl).first(2))
end

begin
  perl = Ppism::RubyToPerl.convert(src)
rescue Ppism::RubyToPerl::Unsupported => e
  abort "#{path}: #{e.message}"
end
if mode == :print
  print perl
  exit
end
ruby_out, ruby_err, = Open3.capture3(RbConfig.ruby, path)
compare("ruby", ruby_out, ruby_err, "perl", *run_perl(perl).first(2))

# Ruby -> Perl: ruby tools/r2p.rb prog.rb   (prints the Perl)
#               ruby tools/r2p.rb --check prog.rb   (runs both and compares)
require_relative "../lib/ppism/ruby_to_perl"
require "open3"
require "rbconfig"

check = ARGV.delete("--check")
path = ARGV[0] or abort "usage: ruby tools/r2p.rb [--check] prog.rb"
src = File.read(path)
begin
  perl = Ppism::RubyToPerl.convert(src)
rescue Ppism::RubyToPerl::Unsupported => e
  abort "#{path}: #{e.message}"
end
unless check
  print perl
  exit
end
ruby_out, ruby_err, = Open3.capture3(RbConfig.ruby, path)
perl_out, perl_err, = Open3.capture3("/usr/bin/perl", "-", stdin_data: perl)
puts "--- ruby", ruby_out, ruby_err
puts "--- perl", perl_out, perl_err
same = ruby_out == perl_out && perl_err.empty?
puts(same ? "same output" : "DIFFERENT")
exit(same ? 0 : 1)

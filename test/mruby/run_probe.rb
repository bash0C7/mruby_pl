# Run by host mruby: mruby test/mruby/run_probe.rb <file.pl> <parser>
src = File.open(ARGV[0]) { |f| f.read }
Ppism.run(src, parser: ARGV[1].to_sym)

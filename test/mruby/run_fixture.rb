# Run by host mruby: mruby test/mruby/run_fixture.rb <file.pl>
src = File.open(ARGV[0]) { |f| f.read }
exit(Ppism.run(src))

# Builds a Perl program ahead of time: ppism turns it into Ruby, the Runtime
# is inlined so the file stands alone, and spinel compiles that to a native
# executable.
#
#   ruby tools/aot.rb source prog.pl > prog.rb
#   SPINEL=/path/to/spinel ruby tools/aot.rb build prog.pl out/prog
#   SPINEL=/path/to/spinel ruby tools/aot.rb bench prog.pl out/prog
#
# Run with CRuby; picorake's aot tasks call it.

unless defined?(Ppism)
  Dir[File.expand_path("../picoruby-ppism/mrblib/*.rb", __dir__)].sort.each { |f| load f }
end

module Aot
  RUNTIME_FILES = Dir[File.expand_path("../picoruby-ppism/mrblib/5*_runtime*.rb", __dir__)].sort

  # Inside a module that defines its own print, spinel resolves
  # Kernel.print to that module's print, which then calls itself forever.
  # From a top-level method it reaches the real one. (A bare print there
  # would not do: mruby would send it to the calling module's print.)
  WRITE_HELPER = "def ppism_write(s)\n  Kernel.print(s)\nend\n"

  def self.source(perl, parser: :descent)
    runtime = RUNTIME_FILES.map { |f| File.read(f) }.join("\n").gsub("Kernel.print(", "ppism_write(")
    code = Ppism.to_ruby(perl, parser: parser)
    "module Ppism\nend\n#{WRITE_HELPER}#{runtime}\nPpism::Runtime.reset\n#{code}\n"
  end

  def self.build(pl, out, spinel)
    rb = "#{out}.rb"
    File.write(rb, source(File.read(pl)))
    system(spinel, rb, "-o", out) or abort "spinel failed on #{rb}"
  end

  # Runs the program under perl, under ppism on the host mruby VM, and as
  # the spinel binary; prints each wall time and whether the outputs agree.
  def self.bench(pl, out, spinel, mruby)
    build(pl, out, spinel)
    runner = File.expand_path("../test/mruby/run_probe.rb", __dir__)
    runs = [["perl", ["perl", pl]], ["ppism on mruby", [mruby, runner, pl, "descent"]], ["ppism + spinel", [out]]]
    outputs = runs.map do |label, argv|
      t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      text = IO.popen(argv, &:read)
      secs = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t
      puts format("%-16s %7.2fs", label, secs)
      text
    end
    puts outputs.uniq.size == 1 ? "outputs agree" : "OUTPUTS DIFFER: #{outputs.inspect}"
  end
end

if $PROGRAM_NAME == __FILE__
  case ARGV[0]
  when "source" then print Aot.source(File.read(ARGV[1]))
  when "build"
    spinel = ENV["SPINEL"] or abort "set SPINEL to the spinel compiler"
    Aot.build(ARGV[1], ARGV[2], spinel)
  when "bench"
    spinel = ENV["SPINEL"] or abort "set SPINEL to the spinel compiler"
    Aot.bench(ARGV[1], ARGV[2], spinel, File.expand_path("../build/mruby/host/bin/mruby", __dir__))
  else abort "usage: ruby tools/aot.rb source FILE.pl | build FILE.pl OUT | bench FILE.pl OUT"
  end
end

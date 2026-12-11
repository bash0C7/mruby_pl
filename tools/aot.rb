# Builds a Perl program ahead of time: ppism turns it into Ruby, the Runtime
# is inlined so the file stands alone, and spinel compiles that to a native
# executable.
#
#   ruby tools/aot.rb source prog.pl > prog.rb
#   ruby tools/aot.rb kernel prog.pl dir     # dir/prog_pl.{rb,rbs} for suppify
#   SPINEL=/path/to/spinel ruby tools/aot.rb build prog.pl out/prog
#   SPINEL=/path/to/spinel ruby tools/aot.rb bench prog.pl out/prog
#
# Run with CRuby; picorake's aot tasks call it.

require_relative "../lib/ppism" unless defined?(Ppism)

module Aot
  LIB = File.expand_path("../lib/ppism", __dir__)
  RUNTIME_FILES = File.readlines(File.join(LIB, "files.txt"), chomp: true)
                      .select { |n| n == "runtime" || n.start_with?("runtime/") }
                      .map { |n| File.join(LIB, "#{n}.rb") }

  # Inside a module that defines its own print, spinel resolves
  # Kernel.print to that module's print, which then calls itself forever.
  # From a top-level method it reaches the real one. (A bare print there
  # would not do: mruby would send it to the calling module's print.)
  WRITE_HELPER = "def ppism_write(s)\n  Kernel.print(s)\nend\n"

  def self.runtime_source
    RUNTIME_FILES.map { |f| File.read(f) }.join("\n").gsub("Kernel.print(", "ppism_write(")
  end

  def self.source(perl, parser: :descent)
    code = Ppism.to_ruby(perl, parser: parser)
    "module Ppism\nend\n#{WRITE_HELPER}#{runtime_source}\nPpism::Runtime.reset\n#{code}\n"
  end

  # The kernel collects the output for its caller instead of printing it.
  # `+=`, not `<<`: spinel leaves a global String unchanged by `<<`.
  KERNEL_WRITE_HELPER = "def ppism_write(s)\n  $ppism_aot_out += s\nend\n"

  # Ruby defines these only at the top level, so they stay outside the
  # method that holds the program's main statements.
  TOP_LEVEL_NODES = %w[DefNode ClassNode ModuleNode]

  # The input of suppify (Ruby, RBS): suppify exports a file's public
  # top-level methods, which need RBS types, and runs its top-level
  # statements when the library loads. So everything but the two entry
  # points is private, and the program runs only when <name> is called:
  #   <name>        () -> String  what the program prints
  #   <name>_source () -> String  the Perl it was built from
  def self.kernel(perl, name, parser: :descent)
    require "prism"
    raise ArgumentError, "not a method name: #{name.inspect}" unless name.match?(/\A[a-z_][a-z0-9_]*\z/)
    stmts = Prism.parse(Ppism.to_ruby(perl, parser: parser)).value.statements.body
    tops, main = stmts.partition { |n| TOP_LEVEL_NODES.include?(n.class.name.split("::").last) }
    rb = +"module Ppism\nend\nprivate\n#{KERNEL_WRITE_HELPER}#{runtime_source}\n"
    rb << tops.map(&:slice).join("\n") << "\n"
    rb << "def ppism_aot_main\n#{main.map(&:slice).join("\n")}\nend\n"
    rb << "public\n"
    rb << "def #{name}\n  $ppism_aot_out = \"\"\n  Ppism::Runtime.reset\n  ppism_aot_main\n  $ppism_aot_out\nend\n"
    rb << "def #{name}_source\n  #{perl.inspect}\nend\n"
    rbs = "class Object\n  def #{name}: () -> String\n  def #{name}_source: () -> String\nend\n"
    [rb, rbs]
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
  when "kernel"
    name = "#{File.basename(ARGV[1], ".pl")}_pl"
    rb, rbs = Aot.kernel(File.read(ARGV[1]), name)
    File.write(File.join(ARGV[2], "#{name}.rb"), rb)
    File.write(File.join(ARGV[2], "#{name}.rbs"), rbs)
  when "build"
    spinel = ENV["SPINEL"] or abort "set SPINEL to the spinel compiler"
    Aot.build(ARGV[1], ARGV[2], spinel)
  when "bench"
    spinel = ENV["SPINEL"] or abort "set SPINEL to the spinel compiler"
    Aot.bench(ARGV[1], ARGV[2], spinel, File.expand_path("../build/mruby/host/bin/mruby", __dir__))
  else abort "usage: ruby tools/aot.rb source FILE.pl | kernel FILE.pl DIR | build FILE.pl OUT | bench FILE.pl OUT"
  end
end

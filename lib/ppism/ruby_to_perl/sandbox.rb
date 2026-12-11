module Ppism
  module RubyToPerl
    # Runs Ruby and keeps what it prints, for the REPL's round trip check.
    # PicoRuby has no way to swap $stdout for a buffer, so the printing
    # methods the converter knows (puts / print / p / printf) are this
    # object's own, which the code run with it as self calls before Kernel's.
    class Sandbox
      def self.run(src)
        box = new
        begin
          box.__run(src)
        rescue => e
          # What it printed before the error, then the error, as a REPL shows it.
          return box.__out + "#{e.class}: #{e.message}\n"
        end
        box.__out
      end

      # A string eval sees the locals where it is called, and the program's
      # own assignments then land on them (a program's `e = ...` overwrote
      # run's box on mruby). Here the only local is the parameter; the
      # program's defs still go to this object alone.
      def __run(__sandbox_src) = instance_eval(__sandbox_src)

      def initialize
        @__out = +""
      end

      def __out = @__out

      def puts(*args)
        @__out << "\n" if args.empty?
        args.each { |a| __puts_one(a) }
        nil
      end

      def print(*args)
        args.each { |a| @__out << a.to_s }
        nil
      end

      def p(*args)
        args.each { |a| @__out << a.inspect << "\n" }
        args.size <= 1 ? args[0] : args
      end

      def printf(fmt, *args)
        @__out << format(fmt, *args)
        nil
      end

      private

      def __puts_one(a)
        if a.is_a?(Array)
          a.each { |x| __puts_one(x) }
        else
          s = a.to_s
          @__out << s
          @__out << "\n" unless s.end_with?("\n")
        end
      end
    end
  end
end

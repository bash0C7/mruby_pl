module Ppism
  # Packages and methods, die / eval, and I/O.
  module Runtime
    # die: the value is the message string, or the object died with.
    class Die < StandardError
      attr_reader :value

      def initialize(value)
        @value = value
        super(value.is_a?(String) ? value : "died")
      end
    end

    # exit: unwinds to Ppism.run, which stops the program there.
    class Exit < StandardError
      attr_reader :code

      def initialize(code)
        @code = code
        super("exit")
      end
    end

    # Each run starts with Perl's defaults for the punctuation variables.
    # The @_ of the last sub that writes to it, for its caller to copy back.
    def self.last_args = @last_args

    def self.last_args=(args)
      @last_args = args
    end

    def self.reset
      $ppism_topic = nil
      $ppism_eval_error = ""
      $ppism_ofs = nil
      $ppism_ors = nil
      $ppism_listsep = nil
      $ppism_subsep = "\x1C"
      @last_match = nil
      @subs = {}
      @isa = {}
      @autoload_vars = {}
      @pos = {}
      @lines = {}
      $ppism_lineno = nil
      @each_pos = {}
      @ends_line = true
    end

    # ---- packages and methods --------------------------------------------

    def self.defsub(name, fn)
      (@subs ||= {})[name] = fn
    end

    def self.find_sub(name)
      (@subs ||= {})[name]
    end

    def self.call_sub(name, *args)
      fn = find_sub(name) || autoload_sub(name[0, name.rindex("::") || 0], name)
      raise Die.new("Undefined subroutine &#{name} called") unless fn
      fn.call(*args)
    end

    def self.sub_ref(name)
      lambda { |*a| call_sub(name, *a) }
    end

    def self.set_isa(package, parents)
      (@isa ||= {})[package] = parents.map { |p| str(p) }
    end

    # A lookup of main's subs by Perl name (Ppism.execute sets it), as those
    # are methods of the program's top object rather than registered subs.
    def self.main_subs=(fn)
      @main_subs = fn
    end

    def self.autoload_var(package, setter)
      (@autoload_vars ||= {})[package] = setter
    end

    def self.autoload_sub(package, called)
      fn = package == "main" && @main_subs ? @main_subs.call("AUTOLOAD") : find_sub("#{package}::AUTOLOAD")
      return nil unless fn
      setter = (@autoload_vars ||= {})[package]
      setter.call(called) if setter
      fn
    end

    def self.resolve_method(klass, name, seen = {})
      return nil if seen[klass]
      seen[klass] = true
      fn = find_sub("#{klass}::#{name}")
      fn ||= @main_subs.call(name) if klass == "main" && @main_subs
      return fn if fn
      ((@isa ||= {})[klass] || []).each do |parent|
        fn = resolve_method(parent, name, seen)
        return fn if fn
      end
      nil
    end

    def self.class_of(inv)
      return inv.blessed if (inv.is_a?(Ref) || inv.is_a?(ScalarRef)) && inv.blessed
      return inv if inv.is_a?(String)
      nil
    end

    def self.call_method(inv, name, *args)
      klass = class_of(inv)
      raise Die.new("Can't call method \"#{name}\" on an undefined value") if inv.nil?
      raise Die.new("Can't call method \"#{name}\" on unblessed reference") if klass.nil?
      called = name.include?("::") ? name : "#{klass}::#{name}"
      at = name.start_with?("SUPER::") ? 0 : name.index("::SUPER::")&.+(2)
      if at
        # Pkg::SUPER::m (the resolver adds Pkg): Pkg's parents, not klass's.
        from = at == 0 ? klass : name[0, at - 2]
        name = name[(at + 7)..-1]
        searched = (@isa ||= {})[from] || []
        fn = nil
        searched.each { |p| fn ||= resolve_method(p, name) }
      elsif name.include?("::")
        klass = name[0, name.rindex("::")]
        name = name[(klass.size + 2)..-1]
        searched = [klass]
        fn = resolve_method(klass, name)
      else
        searched = [klass]
        fn = resolve_method(klass, name)
      end
      return fn.call(inv, *args) if fn
      case name
      when "isa", "DOES" then return bool_val(isa?(inv, args[0]))
      when "can"
        m = resolve_method(klass, str(args[0]))
        return m ? m : ""
      when "import", "unimport" then return list_ret
      when "new"
        nil
      end
      unless name == "VERSION"
        searched.each do |start|
          ancestors(start).each do |package|
            fn = autoload_sub(package, called)
            return fn.call(inv, *args) if fn
          end
        end
      end
      raise Die.new("Can't locate object method \"#{name}\" via package \"#{klass}\"")
    end

    def self.isa?(inv, klass)
      c = class_of(inv)
      return false if c.nil?
      ancestors(c).include?(str(klass))
    end

    def self.ancestors(c, out = [])
      return out if out.include?(c)
      out << c
      ((@isa ||= {})[c] || []).each { |p| ancestors(p, out) }
      out
    end

    def self.bless(ref, klass)
      ref.blessed = str(klass)
      ref
    end

    def self.ref(v)
      case v
      when Ref, ScalarRef then v.blessed || v.kind
      when Proc then "CODE"
      when Qr then "Regexp"
      else ""
      end
    end

    # wantarray: the caller says which context the call is in.
    def self.in_context(list)
      saved = $ppism_want
      $ppism_want = list
      yield
    ensure
      $ppism_want = saved
    end

    def self.wantarray
      $ppism_want.nil? ? nil : bool_val($ppism_want)
    end

    def self.call_code(f, *args)
      raise Die.new("Not a CODE reference") unless f.respond_to?(:call)
      f.call(*args)
    end

    # ---- die, warn, eval ---------------------------------------------------

    # die LIST: a message without a final newline gets " at - line N.".
    def self.die_error(line, *items)
      if items.size == 1 && !items[0].is_a?(String) && !items[0].nil? && !items[0].is_a?(Integer) && !items[0].is_a?(Float)
        return Die.new(items[0])
      end
      msg = items.map { |v| str(v) }.join
      msg = "Died" if msg.empty?
      msg += " at - line #{line}.\n" unless msg.end_with?("\n")
      Die.new(msg)
    end

    def self.die_value(e)
      return e.value if e.is_a?(Die)
      "#{e.message}\n"
    end

    def self.warn(line, *items)
      msg = items.map { |v| str(v) }.join
      msg = "Warning: something's wrong" if msg.empty?
      msg += " at - line #{line}.\n" unless msg.end_with?("\n")
      stderr_print(msg)
      1
    end

    # Remembers whether stdout stands at the start of a line, so the demo can
    # put its next header on a fresh line.
    def self.out(s)
      if @capture
        @capture << s
      else
        Kernel.print(s)
      end
      @ends_line = s.end_with?("\n") unless s.empty?
      nil
    end

    def self.ends_line? = @ends_line != false

    # What the program prints goes to a String instead, for Ppism.capture.
    def self.capturing
      @capture = String.new
      yield
      @capture
    ensure
      @capture = nil
    end

    # $stderr first, so a caller that swaps it (minitest's capture_io) sees
    # warn and die; a VM without it falls back to STDERR or stdout.
    def self.stderr_print(s)
      if $stderr
        $stderr.print(s)
      elsif Object.const_defined?(:STDERR)
        STDERR.print(s)
      else
        Kernel.print(s)
      end
    end

    def self.eval_block
      v = yield
      $ppism_eval_error = ""
      v
    rescue Exit => e
      raise e
    rescue => e
      $ppism_eval_error = die_value(e)
      nil
    end

    # eval STRING: the string is Perl, so it goes through ppism again.
    def self.eval_perl(src, b)
      code = Ppism.to_ruby(str(src))
      v = eval(code, b)
      $ppism_eval_error = ""
      v
    rescue Exit => e
      raise e
    rescue => e
      $ppism_eval_error = die_value(e)
      nil
    end

    def self.exit(code)
      raise Exit.new(num(code).to_i)
    end

    # ---- I/O -----------------------------------------------------------------

    def self.out_text(items)
      sep = $ppism_ofs.nil? ? "" : str($ppism_ofs)
      items.map { |v| str(v) }.join(sep) + ($ppism_ors.nil? ? "" : str($ppism_ors))
    end

    # <DATA>: the text after __DATA__ / __END__.
    class DataHandle
      def initialize(text)
        @lines = text.nil? ? [] : text.lines
      end

      def gets
        @lines.shift
      end

      def eof?
        @lines.empty?
      end
    end

    def self.set_data(text)
      @data = DataHandle.new(text)
    end

    def self.handle(fh)
      return @data if fh == "DATA" && @data
      return fh unless fh.is_a?(String)
      return STDERR if fh == "STDERR" && Object.const_defined?(:STDERR)
      return STDIN if fh == "STDIN" && Object.const_defined?(:STDIN)
      nil
    end

    def self.print_to(fh, *items)
      io = handle(fh)
      io ? io.print(out_text(items)) : out(out_text(items))
      1
    end

    def self.say_to(fh, *items)
      print_to(fh, *items, "\n")
    end

    def self.printf_to(fh, fmt, *items)
      io = handle(fh)
      text = sprintf(fmt, *items)
      io ? io.print(text) : out(text)
      1
    end

    # open(my $fh, "<", \$text) and ">" / ">>": a handle on a scalar instead
    # of a file. Reading goes through the scalar's string line by line;
    # writing appends to the scalar (">" empties it first).
    class ScalarHandle
      def initialize(ref, mode)
        @ref = ref
        @ref.set("") if mode == ">" || @ref.get.nil?
        @lines = mode == "<" ? Runtime.str(@ref.get).lines : []
      end

      def gets = @lines.shift

      def eof? = @lines.empty?

      def print(s)
        @ref.set(Runtime.str(@ref.get) + s)
        nil
      end

      def close = nil
    end

    def self.open(mode, path = nil)
      return ScalarHandle.new(path, str(mode).strip) if path.is_a?(ScalarRef)
      if path.nil?
        m = str(mode).strip
        if m.start_with?(">>")
          mode = ">>"
          path = m[2..-1].strip
        elsif m.start_with?(">")
          mode = ">"
          path = m[1..-1].strip
        else
          mode = "<"
          path = m.start_with?("<") ? m[1..-1].strip : m
        end
      end
      rmode = { "<" => "r", ">" => "w", ">>" => "a", "+<" => "r+" }[str(mode).strip] || "r"
      File.open(str(path), rmode)
    rescue => e
      $ppism_errno = e.message
      nil
    end

    # close also resets $. (perl prints 0 for it after a close).
    def self.close(fh)
      fh.close if fh.respond_to?(:close)
      if @lines && @lines.key?(fh)
        @lines.delete(fh)
        $ppism_lineno = 0
      end
      1
    end

    # Each line read counts on its handle, and $. is the count of the handle
    # read last.
    def self.readline(fh)
      io = handle(fh)
      return nil if io.nil?
      line = io.gets
      if line
        @lines ||= {}
        @lines[fh] = (@lines[fh] || 0) + 1
        $ppism_lineno = @lines[fh]
      end
      line
    rescue
      nil
    end

    # -e -f -d -s -z -r -w -x -l: 1 or "" as perl's tests answer, -s the size
    # ("" when empty), and undef when the file is not there.
    def self.filetest(op, path)
      return nil unless Object.const_defined?(:File)
      p = str(path)
      return nil unless File.exist?(p) || (op == "l" && File.symlink?(p))
      case op
      when "e" then 1
      when "f" then bool_val(File.file?(p))
      when "d" then bool_val(File.directory?(p))
      when "s" then (n = File.size(p)) > 0 ? n : ""
      when "z" then bool_val(File.size(p) == 0)
      when "r" then bool_val(File.readable?(p))
      when "w" then bool_val(File.writable?(p))
      when "x" then bool_val(File.executable?(p))
      when "l" then bool_val(File.symlink?(p))
      end
    end

    # unlink LIST: how many of the files it removed.
    def self.unlink(*files)
      return 0 unless Object.const_defined?(:File)
      files.flatten.count do |f|
        begin
          File.delete(str(f))
          true
        rescue
          false
        end
      end
    end

    def self.readlines(fh)
      out = []
      while (l = readline(fh))
        out << l
      end
      out
    end

    def self.eof?(fh)
      io = handle(fh)
      io.nil? || io.eof?
    end

    def self.localtime(t)
      tm = t.nil? ? Time.now : Time.at(num(t).to_i)
      [tm.sec, tm.min, tm.hour, tm.day, tm.month - 1, tm.year - 1900, tm.wday, tm.yday - 1, 0]
    end
  end
end

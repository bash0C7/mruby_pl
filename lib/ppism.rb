# ppism: Perl -> Ruby source, run on CRuby or, as picoruby-ppism, on PicoRuby.
#
# PicoRuby has no require: picoruby-ppism/mrbgem.rake reads the
# require_relative lines below and compiles those files, then this one, into
# one irep. So these lines stay one per file, in an order that loads (only
# racc_parser needs racc_runtime first).
unless RUBY_ENGINE == "mruby"
  require_relative "ppism/errors"
  require_relative "ppism/parse_result"
  require_relative "ppism/node"
  require_relative "ppism/names"
  require_relative "ppism/lexer"
  require_relative "ppism/constants"
  require_relative "ppism/token_rewrite"
  require_relative "ppism/interpolation"
  require_relative "ppism/descent_parser"
  require_relative "ppism/racc_runtime"
  require_relative "ppism/racc_parser"
  require_relative "ppism/emitter"
  require_relative "ppism/resolver"
  require_relative "ppism/int_inference"
  require_relative "ppism/runtime"
  require_relative "ppism/runtime/data"
  require_relative "ppism/runtime/regex"
  require_relative "ppism/runtime/oo_io"
end

module Ppism
  # The parser strategies, all producing the same tree (design doc section 7).
  # A strategy is available once its class is loaded: RaccParser comes from
  # Racc-generated Ruby, LramaParser from Lrama-generated C.
  STRATEGIES = [:descent, :racc, :lrama]
  STRATEGY_CLASSES = { descent: :DescentParser, racc: :RaccParser, lrama: :LramaParser }

  def self.available_parsers
    STRATEGIES.select { |s| const_defined?(STRATEGY_CLASSES[s]) }
  end

  def self.lex(src)
    Lexer.new(src).tokens
  end

  def self.to_ruby(src, parser: :descent)
    compile(src, parser)[0]
  end

  # Runs in the binding of a fresh object, so each program gets its own
  # top level: its subs become that object's singleton methods instead of
  # methods on Ppism or on Object.
  # Returns the exit status perl would end with: 0, the n of exit n, or 255
  # after a die that nobody catches, whose message goes to STDERR.
  def self.run(src, parser: :descent)
    code, data = compile(src, parser)
    begin
      execute(code, data)
    rescue => e
      Runtime.stderr_print(Runtime.str(Runtime.die_value(e)))
      255
    end
  end

  # Like run, but returns what the program printed instead of printing it.
  def self.capture(src, parser: :descent)
    code, data = compile(src, parser)
    Runtime.capturing { execute(code, data) }
  end

  # [Ruby code, the text after __END__ / __DATA__ for <DATA>]; raises the
  # ParseError of a program that does not parse.
  def self.compile(src, parser)
    result, data = parse_with_data(src, parser)
    raise result.errors[0] unless result.success?
    [Emitter.new(result.value).emit, data]
  end

  # exit unwinds to here, and its code (mod 256, as the OS keeps it) is the
  # status returned; a program that runs off its end returns 0.
  def self.execute(code, data = nil)
    Runtime.reset
    Runtime.set_data(data)
    obj = Object.new
    top = obj.instance_eval { binding }
    # main's subs are obj's methods, under the names the Resolver gives them.
    Runtime.main_subs = lambda do |name|
      m = Names.sub_name(name)
      obj.respond_to?(m, true) ? lambda { |*a| obj.send(m, *a) } : nil
    end
    eval(code, top)
    0
  rescue Runtime::Exit => e
    e.code & 255
  end

  # The REPL front: shows the Ruby that the Perl became, then runs it.
  # Problems are printed, not raised, because the caller is a UI that only
  # shows captured output.
  def self.demo(src, parser = :descent)
    result, data = parse_with_data(src, parser)
    unless result.success?
      puts "parse error: #{result.errors[0].message}"
      return
    end
    code = Emitter.new(result.value).emit
    puts "# Output"
    begin
      execute(code, data)
    rescue Runtime::Die => e
      Runtime.out(Runtime.str(e.value))
    rescue => e
      Runtime.out("#{e.class}: #{e.message}\n")
    end
    puts unless Runtime.ends_line?
    puts "# Ruby (#{parser})"
    puts code
  end

  def self.parse(src, parser: :descent)
    parse_with_data(src, parser)[0]
  end

  # [ParseResult, the text after __END__ / __DATA__], from one pass of the
  # lexer: the tokens go to the parser and the lexer keeps the data.
  def self.parse_with_data(src, parser)
    raise ArgumentError, "unknown parser: #{parser.inspect}" unless STRATEGIES.include?(parser)
    unless available_parsers.include?(parser)
      raise NotImplementedError, "parser #{parser} is not built into this ppism"
    end
    lexer = Lexer.new(src)
    begin
      tokens = TokenRewrite.rewrite(Constants.rewrite(lexer.tokens))
      klass = const_get(STRATEGY_CLASSES[parser])
      [ParseResult.new(klass.new(tokens).parse, []), lexer.data]
    rescue ParseError => e
      [ParseResult.new(nil, [e]), nil]
    end
  end
end

# The hand-written half of Prism on mruby; the node classes are generated
# (templates/nodes.rb.erb). A position is one Integer, start << 32 | length,
# and becomes a Location only when it is asked for.
module PrismAST
  class Location
    attr_reader :start_offset, :length

    def initialize(source, packed)
      @source = source
      @start_offset = packed >> 32
      @length = packed & 0xffffffff
    end

    def end_offset = @start_offset + @length
    def slice = @source.byteslice(@start_offset, @length)
    def start_line = @source.byteslice(0, @start_offset).count("\n") + 1
    def end_line = @source.byteslice(0, end_offset).count("\n") + 1

    def start_column
      head = @source.byteslice(0, @start_offset)
      # Not rindex: with MRB_UTF8_STRING it counts characters, not bytes.
      nl = head.byterindex("\n")
      nl ? head.bytesize - nl - 1 : head.bytesize
    end

    def inspect = "#<PrismAST::Location @start_offset=#{@start_offset} @length=#{@length}>"
  end

  class Node
    attr_reader :flags

    def location = Location.new(@source, @location)
    def slice = location.slice
    def start_offset = @location >> 32
    def newline? = (@flags & 1) != 0
    def static_literal? = (@flags & 2) != 0
    def compact_child_nodes = child_nodes.compact
    def inspect = "#<#{self.class} #{location.slice.inspect}>"

    private

    def __location(packed) = packed && Location.new(@source, packed)
  end

  class ParseError
    attr_reader :message

    def location = Location.new(@source, @location)
    def inspect = "#<PrismAST::ParseError #{@message.inspect}>"
  end

  class ParseWarning < ParseError
  end

  class ParseResult
    attr_reader :value, :errors, :warnings, :source

    def initialize(value, errors, warnings, source)
      @value = value
      @errors = errors
      @warnings = warnings
      @source = source
    end

    def success? = @errors.empty?
    def failure? = !success?
  end
end

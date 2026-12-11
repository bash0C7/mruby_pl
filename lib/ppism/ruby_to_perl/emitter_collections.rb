module Ppism
  module RubyToPerl
    # Arrays, ranges and the block methods on them. A Ruby Array is a Perl
    # array reference ($a, @$a, $a->[0]), so `b = a` shares it as in Ruby.
    class Emitter
      # Methods whose result is a new array: Perl builds them as a list,
      # and only wraps the list in [...] when a reference is wanted.
      LIST_METHODS = %i[map collect select filter reject sort reverse dup uniq to_a sort_by].freeze

      private

      def deref(e)
        return "@_" if e.code == "\\@_"
        e.code =~ /\A\$\w+\z/ ? "@#{e.code}" : "@{#{e.code}}"
      end

      def last_index(e)
        e.code =~ /\A\$\w+\z/ ? "$##{e.code}" : "$\#{#{e.code}}"
      end

      # $a->[0], and $a->[0][1] for a chain.
      def subscript(base, open, key, close)
        return Exp.new("$_[#{key}]", ATOM) if base.code == "\\@_"
        arrow = base.code =~ /\A\$\w+(->)?[\[{].*[\]}]\z/ ? "" : "->"
        Exp.new("#{paren(base, ATOM)}#{arrow}#{open}#{key}#{close}", ATOM)
      end

      # A Perl list (not a reference) with the elements of an array or range.
      def list_of(node)
        node = node.body.body[0] while node.is_a?(Prism::ParenthesesNode) && node.body.body.size == 1
        case node
        when Prism::ArrayNode
          "(" + node.elements.map { |e| paren(expr(e), ASSIGN) }.join(", ") + ")"
        when Prism::RangeNode then range_list(node)
        else
          t = type(node)
          if node.is_a?(Prism::CallNode) && runtime?(node.receiver) && (list = runtime_list(node))
            return list
          end
          return expr(node).code if node.is_a?(Prism::CallNode) && node.receiver.nil? && perl_sub?(node.name)
          if node.is_a?(Prism::CallNode) && node.receiver && LIST_METHODS.include?(node.name) &&
             (Type.array?(type(node.receiver)) || type(node.receiver) == Type::RANGE)
            return list_call(node)
          end
          fail!("#{Type.show(t)} used as a list", node) unless Type.array?(t)
          e = expr(node)
          # [split ...] / [keys ...] are built from a list: use the list.
          if node.is_a?(Prism::CallNode) && %i[split chars keys values].include?(node.name) && e.code =~ /\A\[(.*)\]\z/m
            return "(#{$1})"
          end
          deref(e)
        end
      end

      def range_list(node)
        node = node.body.body[0] while node.is_a?(Prism::ParenthesesNode)
        fail!("a range that is not a literal", node) unless node.is_a?(Prism::RangeNode)
        [node.left, node.right].each do |e|
          fail!("an endless range", node) unless e
          fail!("a range of #{Type.show(type(e))}", e) unless type(e) == Type::INT
        end
        hi = expr(node.right)
        hi = binary("-", hi, Exp.new("1", ATOM), ADD) if node.exclude_end?
        "(#{paren(expr(node.left), RANGE + 1)} .. #{paren(hi, RANGE + 1)})"
      end

      def array_call(node, rt, as)
        recv = node.receiver
        l = expr(recv)
        elem = Type.elem(rt)
        case node.name
        when :size, :length, :count
          fail!("count with an argument", node) unless as.empty?
          Exp.new("scalar(#{deref(l)})", ATOM)
        when :empty? then Exp.new("!#{deref(l)}", UNARY)
        when :first then subscript(l, "[", "0", "]")
        when :last then subscript(l, "[", "-1", "]")
        when :[]
          fail!("a slice like a[1, 2]", node) unless as.size == 1 && !as[0].is_a?(Prism::RangeNode)
          subscript(l, "[", expr(as[0]).code, "]")
        when :[]=
          Exp.new("#{subscript(l, "[", expr(as[0]).code, "]").code} = #{paren(expr(as[1]), ASSIGN)}", ASSIGN)
        when :push, :<<
          Exp.new("push(#{deref(l)}, #{as.map { |a| paren(expr(a), ASSIGN) }.join(", ")})", ATOM)
        when :unshift
          Exp.new("unshift(#{deref(l)}, #{as.map { |a| paren(expr(a), ASSIGN) }.join(", ")})", ATOM)
        when :pop then Exp.new(deref(l) == "@_" ? "pop" : "pop(#{deref(l)})", ATOM)
        when :shift then Exp.new(deref(l) == "@_" ? "shift" : "shift(#{deref(l)})", ATOM)
        when :join
          sep = as[0] ? expr(as[0]).code : '""'
          Exp.new("join(#{sep}, #{shown_list(recv, elem)})", ATOM)
        when :sum
          fail!("sum of #{Type.show(elem)}", node) unless elem == Type::INT
          Exp.new("#{list_util(:sum0)}(#{list_of(recv)})", ATOM)
        when :min, :max
          fn = Type.stringy?(elem) ? "#{node.name}str" : node.name.to_s
          fail!("#{node.name} of #{Type.show(elem)}", node) unless Type.stringy?(elem) || Type.numeric?(elem)
          Exp.new("#{list_util(fn.to_sym)}(#{list_of(recv)})", ATOM)
        when :include?
          fail!("include? on objects (Perl would compare references)", node) unless Type.stringy?(elem) || Type.numeric?(elem)
          eq = Type.stringy?(elem) ? "eq" : "=="
          Exp.new("scalar(grep { $_ #{eq} #{paren(expr(as[0]), EQ + 1)} } #{list_of(recv)}) > 0", REL)
        when :+
          Exp.new("[#{list_of(recv)}, #{list_of(as[0])}]", ATOM)
        when :inspect, :to_s then inspect_of(rt, l, node)
        when :reduce, :inject then symbol_reduce(node, elem)
        else
          return Exp.new("[#{list_call(node)}]", ATOM) if LIST_METHODS.include?(node.name)
          fail!("#{Type.show(rt)}##{node.name}", node)
        end
      end

      def range_call(node, as)
        recv = node.receiver
        case node.name
        when :to_a then Exp.new("[#{list_of(recv)}]", ATOM)
        when :sum then Exp.new("#{list_util(:sum0)}(#{list_of(recv)})", ATOM)
        when :size, :count then Exp.new("scalar(@{[#{list_of(recv)}]})", ATOM)
        when :reduce, :inject then symbol_reduce(node, Type::INT)
        else
          return Exp.new("[#{list_call(node)}]", ATOM) if LIST_METHODS.include?(node.name)
          fail!("Range##{node.name}", node)
        end
      end

      # reduce(:+) / reduce(:*) on numbers.
      def symbol_reduce(node, elem)
        as = args(node)
        op = as[0]
        unless as.size == 1 && op.is_a?(Prism::SymbolNode) && %w[+ *].include?(op.unescaped) && Type.numeric?(elem)
          fail!("reduce other than reduce(:+) / reduce(:*) on numbers", node)
        end
        fn = op.unescaped == "+" ? :sum0 : :product
        Exp.new("#{list_util(fn)}(#{list_of(node.receiver)})", ATOM)
      end

      def list_util(fn)
        (@list_util ||= []) << fn
        "List::Util::#{fn}"
      end

      # The list form of a method that makes a new array.
      def list_call(node)
        recv = node.receiver
        rt = type(recv)
        elem = rt == Type::RANGE ? Type::INT : Type.elem(rt)
        src = list_of(recv)
        case node.name
        when :map, :collect then "map #{block_fn(node, :value)} #{src}"
        when :select, :filter then "grep #{block_fn(node, :cond)} #{src}"
        when :reject then "grep #{block_fn(node, :not)} #{src}"
        when :sort
          fail!("sort with a block", node) if node.block
          fail!("sort of #{Type.show(elem)}", node) unless Type.stringy?(elem) || Type.numeric?(elem)
          Type.numeric?(elem) ? "sort { #{sort_var("a")} <=> #{sort_var("b")} } #{src}" : "sort #{src}"
        when :sort_by
          key = block_fn(node, :value)
          cmp = Type.numeric?(type(node.block.body)) ? "<=>" : "cmp"
          "map { $_->[1] } sort { #{sort_var("a")}->[0] #{cmp} #{sort_var("b")}->[0] } map { [do #{key}, $_] } #{src}"
        when :reverse then "reverse #{src}"
        when :dup, :to_a then src
        when :uniq then "do { my %seen; grep { !$seen{$_}++ } #{src} }"
        end
      end

      # Strings for each element, as Ruby's join / puts would show them.
      def shown_list(recv, elem)
        src = list_of(recv)
        return src if [Type::NONE, Type::INT, Type::STR, Type::SYM, Type::PL].include?(elem)
        ok = Type.nullable?(elem) || elem == Type::FLOAT || elem == Type::BOOL || Type.obj?(elem)
        fail!("join of #{Type.show(elem)}", recv) unless ok
        with_alias({}) do
          shown = to_s_of_value(elem, Exp.new("$_", ATOM), recv)
          "map { #{shown.code} } #{src}"
        end
      end

      # sort and reduce see their operands as the globals $a and $b, which a
      # Ruby local named a or b (my $a) would hide.
      def sort_var(name)
        @lexical_ab = program_has_ab? if @lexical_ab.nil?
        return "$#{name}" unless @lexical_ab
        @class ? "$#{@class[:name]}::#{name}" : "$::#{name}"
      end

      def program_has_ab?
        found = false
        walk = lambda do |n|
          return if n.nil? || found
          found = true if n.respond_to?(:locals) && (n.locals & %i[a b]).any?
          n.compact_child_nodes.each { |c| walk.call(c) }
        end
        walk.call(@program)
        found
      end

      def to_s_of_value(t, e, node)
        if Type.nullable?(t)
          shown = to_s_of(Type.without_nil(t), e, node)
          return Exp.new("defined(#{e.code}) ? #{paren(shown, COND + 1)} : \"\"", COND)
        end
        to_s_of(t, e, node)
      end

      def with_alias(map)
        saved = @alias
        @alias = (@alias || {}).merge(map)
        yield
      ensure
        @alias = saved
      end

      # { BODY } for map / grep. A one-expression body names the element
      # $_ directly; a longer one copies it into the Ruby name first.
      def block_fn(node, mode)
        block = node.block
        fail!("#{node.name} without a block", node) unless block.is_a?(Prism::BlockNode)
        names = block_param_names(block)
        fail!("#{node.name} with #{names.size} block parameters", node) if names.size > 1
        body = block.body ? block.body.body : []
        fail!("an empty block", node) if body.empty?
        value = lambda do |n|
          case mode
          when :value then expr(n)
          when :cond then cond(n)
          when :not then Exp.new("!#{paren(cond(n), UNARY)}", UNARY)
          end
        end
        if body.size == 1 && !has_block?(body[0]) && !(names[0] && writes?(body[0], names[0]))
          code = with_alias(names[0] ? { names[0] => "$_" } : {}) { value.call(body[0]).code }
          return "{ #{code} }"
        end
        depth = (@depth || 0) + 1
        lines = []
        lines << ind(depth) + "my #{pvar(names[0])} = $_;" if names[0]
        lines.concat(scope_lines(block, names, depth, body[0..-2]))
        lines << ind(depth) + value.call(body[-1]).code + ";"
        "{\n#{lines.join("\n")}\n#{ind(depth - 1)}}"
      end

      # Statements of a block body with the block's own locals declared.
      def scope_lines(block, names, depth, stmts)
        fake = Struct.new(:body).new(stmts)
        locals_scope = Struct.new(:locals).new(block.locals)
        scope_body(fake, locals_scope, names, depth)
      end

      def has_block?(node)
        return false if node.nil?
        return true if node.is_a?(Prism::BlockNode)
        node.compact_child_nodes.any? { |c| has_block?(c) }
      end

      def writes?(node, name)
        return false if node.nil?
        return true if VAR_NODES.drop(1).any? { |k| node.is_a?(k) } && node.name == name
        node.compact_child_nodes.any? { |c| writes?(c, name) }
      end

      def block_param_names(block)
        params = block.parameters
        return [] unless params
        params.parameters ? params.parameters.requireds.map(&:name) : []
      end

      # ---- block statements: each and friends become Perl loops

      def block_stmt(node, depth)
        block = node.block
        recv = node.receiver
        return nil unless block.is_a?(Prism::BlockNode) && recv
        rt = type(recv)
        return nil if Type.obj?(Type.without_nil(rt)) || recv.is_a?(Prism::ConstantReadNode)
        names = block_param_names(block)
        pad = ind(depth)
        case node.name
        when :map!, :collect!
          fail!("map! on something that is not a variable", node) unless plain?(recv)
          l = deref(expr(recv))
          [pad + "#{l} = map #{block_fn(node, :value)} #{l};"]
        when :each
          return hash_each(node, depth) if Type.hash?(rt)
          return nil unless Type.array?(rt) || rt == Type::RANGE
          loop_over(list_of(recv), names, block, depth)
        when :each_with_index
          fail!("each_with_index on something that is not a variable", node) unless plain?(recv)
          v = expr(recv)
          i = names[1] ? pvar(names[1]) : "$i"
          head = "for my #{i} (0 .. #{last_index(v)}) {"
          first = names[0] ? ["#{pvar(names[0])} = #{subscript(v, "[", i, "]").code}"] : []
          [pad + head, *first.map { |f| ind(depth + 1) + "my #{f};" },
           *scope_body(block.body, block, names, depth + 1), pad + "}"]
        when :times
          loop_over("(0 .. #{paren(binary("-", expr(recv), Exp.new("1", ATOM), ADD), RANGE + 1)})", names, block, depth)
        when :upto
          loop_over("(#{paren(expr(recv), RANGE + 1)} .. #{paren(expr(args(node)[0]), RANGE + 1)})", names, block, depth)
        when :downto
          loop_over("reverse(#{paren(expr(args(node)[0]), RANGE + 1)} .. #{paren(expr(recv), RANGE + 1)})", names, block, depth)
        when :step
          as = args(node)
          fail!("step needs a limit and a step", node) unless as.size == 2
          v = names[0] ? pvar(names[0]) : "$i"
          step = expr(as[1])
          up = as[1].is_a?(Prism::IntegerNode) && as[1].value > 0
          fail!("step with a step that is not a positive literal", node) unless up
          ["#{pad}for (my #{v} = #{expr(recv).code}; #{v} <= #{paren(expr(as[0]), REL + 1)}; #{v} += #{step.code}) {",
           *scope_body(block.body, block, names, depth + 1), pad + "}"]
        end
      end

      # for my $x (LIST) { ... }. Perl's loop variable is an alias of the
      # element, so a body that assigns to it gets a copy instead.
      def loop_over(src, names, block, depth)
        pad = ind(depth)
        fail!("more than one block parameter here", block) if names.size > 1
        body = scope_body(block.body, block, names, depth + 1)
        if names.empty?
          [pad + "for (#{src.delete_prefix("(").delete_suffix(")")}) {", *body, pad + "}"]
        elsif writes?(block.body, names[0])
          [pad + "for (#{src.delete_prefix("(").delete_suffix(")")}) {", ind(depth + 1) + "my #{pvar(names[0])} = $_;", *body, pad + "}"]
        else
          [pad + "for my #{pvar(names[0])} #{src.start_with?("(") ? src : "(#{src})"} {", *body, pad + "}"]
        end
      end

      def block_value_call(node, rt)
        case node.name
        when :count then Exp.new("scalar(grep #{block_fn(node, :cond)} #{list_of(node.receiver)})", ATOM)
        when :any? then Exp.new("scalar(grep #{block_fn(node, :cond)} #{list_of(node.receiver)}) > 0", REL)
        when :none? then Exp.new("scalar(grep #{block_fn(node, :cond)} #{list_of(node.receiver)}) == 0", EQ)
        when :all? then Exp.new("scalar(grep #{block_fn(node, :not)} #{list_of(node.receiver)}) == 0", EQ)
        when :sum then Exp.new("#{list_util(:sum0)}(map #{block_fn(node, :value)} #{list_of(node.receiver)})", ATOM)
        when :inject, :reduce then reduce_value(node)
        else
          return Exp.new("[#{list_call(node)}]", ATOM) if LIST_METHODS.include?(node.name)
          fail!("#{node.name} with a block as a value", node)
        end
      end

      def reduce_value(node)
        block = node.block
        names = block_param_names(block)
        fail!("reduce needs two block parameters", node) unless names.size == 2
        body = block.body ? block.body.body : []
        fail!("reduce with a block of several statements", node) unless body.size == 1
        init = args(node)[0]
        code = with_alias(names[0] => sort_var("a"), names[1] => sort_var("b")) { expr(body[0]).code }
        list = list_of(node.receiver)
        list = "#{paren(expr(init), ASSIGN)}, #{list}" if init
        Exp.new("#{list_util(:reduce)}(sub { #{code} }, #{list})", ATOM)
      end

      # first, *rest = list
      def multi_rest(node, depth, declare)
        fail!("splat from something that is not a variable", node) unless plain?(node.value)
        v = expr(node.value)
        my = declare.empty? ? "" : "my "
        n = node.lefts.size
        lines = node.lefts.each_with_index.map do |t, i|
          ind(depth) + "#{my}#{pvar(t.name)} = #{subscript(v, "[", i.to_s, "]").code};"
        end
        rest = pvar(node.rest.expression.name)
        lines << ind(depth) + "#{my}#{rest} = [#{deref(v)}[#{n} .. #{last_index(v)}]];"
      end

      # ---- hashes: a reference to a hash tied to RbHash, which keeps
      # Ruby's insertion order for keys / values / each.

      def hash_literal(node)
        kt = Type.hash_key(type(node))
        fail!("hash keys of more than one type (#{Type.show(kt)})", node) if kt.size > 1
        fail!("#{Type.show(kt)} as hash keys (Perl keys are strings)", node) if Type.obj?(kt) || Type.proc?(kt)
        items = node.elements.map do |a|
          "#{paren(expr(a.key), ASSIGN)} => #{paren(expr(a.value), ASSIGN)}"
        end
        Exp.new("#{helper(:rb_hash)}(#{items.join(", ")})", ATOM)
      end

      def hash_new(node)
        as = args(node)
        return Exp.new("#{helper(:rb_hash)}()", ATOM) if as.empty?
        Exp.new("#{helper(:rb_hash_default)}(#{paren(expr(as[0]), ASSIGN)})", ATOM)
      end

      def hash_deref(e)
        e.code =~ /\A\$\w+\z/ ? "%#{e.code}" : "%{#{e.code}}"
      end

      def hash_call(node, rt, as)
        kt = Type.hash_key(rt)
        fail!("#{Type.show(kt)} as hash keys (Perl keys are strings)", node) if Type.obj?(kt) || Type.proc?(kt)
        recv = node.receiver
        l = expr(recv)
        case node.name
        when :[] then subscript(l, "{", expr(as[0]).code, "}")
        when :[]=
          Exp.new("#{subscript(l, "{", expr(as[0]).code, "}").code} = #{paren(expr(as[1]), ASSIGN)}", ASSIGN)
        when :fetch
          fail!("fetch without a default", node) unless as.size == 2
          fail!("fetch on a hash that is not a variable", node) unless plain?(recv)
          k = expr(as[0])
          Exp.new("exists(#{subscript(l, "{", k.code, "}").code}) ? #{subscript(l, "{", k.code, "}").code} : #{paren(expr(as[1]), COND)}", COND)
        when :size, :length, :count then Exp.new("scalar(keys #{hash_deref(l)})", ATOM)
        when :empty? then Exp.new("!#{hash_deref(l)}", UNARY)
        when :key?, :has_key?, :include?, :member?
          Exp.new("exists(#{subscript(l, "{", expr(as[0]).code, "}").code})", ATOM)
        when :delete then Exp.new("delete(#{subscript(l, "{", expr(as[0]).code, "}").code})", ATOM)
        when :keys then Exp.new("[keys #{hash_deref(l)}]", ATOM)
        when :values then Exp.new("[values #{hash_deref(l)}]", ATOM)
        when :inspect, :to_s then inspect_of(rt, l, node)
        else
          fail!("#{Type.show(rt)}##{node.name}", node)
        end
      end

      def hash_each(node, depth)
        recv = node.receiver
        fail!("each on a hash that is not a variable", node) unless plain?(recv)
        names = block_param_names(node.block)
        fail!("each on a hash needs |key, value|", node) unless names.size == 2
        h = expr(recv)
        k = pvar(names[0])
        pad = ind(depth)
        [pad + "for my #{k} (keys #{hash_deref(h)}) {",
         ind(depth + 1) + "my #{pvar(names[1])} = #{subscript(h, "{", k, "}").code};",
         *scope_body(node.block.body, node.block, names, depth + 1), pad + "}"]
      end

      def hash_inspect(t, e, node)
        unless e.code =~ /\A\$\w+\z/
          inner = hash_inspect(t, Exp.new("$h", ATOM), node)
          return Exp.new("do { my $h = #{e.code}; #{inner.code} }", ATOM)
        end
        kt = Type.hash_key(t)
        vt = Type.hash_value(t)
        return Exp.new('"{}"', ATOM) if kt.empty?
        value = inspect_of(vt, subscript(e, "{", "$_", "}"), node)
        pair = if kt == Type::SYM
                 "\"$_: \" . #{paren(value, ADD + 1)}"
               else
                 "#{paren(inspect_of(kt, Exp.new("$_", ATOM), node), ADD + 1)} . \" => \" . #{paren(value, ADD + 1)}"
               end
        Exp.new("\"{\" . join(\", \", map { #{pair} } keys #{hash_deref(e)}) . \"}\"", ADD)
      end

      # ---- inspect: Ruby's p / inspect / Array#to_s, built from the type

      def inspect_of(t, e, node)
        if Type.nullable?(t)
          inner = inspect_of(Type.without_nil(t), e, node)
          return Exp.new("defined(#{e.code}) ? #{paren(inner, COND + 1)} : \"nil\"", COND)
        end
        case t
        when Type::INT, Type::PL then e
        when Type::FLOAT then Exp.new("#{helper(:rb_fstr)}(#{e.code})", ATOM)
        when Type::STR then Exp.new("#{helper(:rb_qstr)}(#{e.code})", ATOM)
        when Type::SYM then Exp.new("\":\" . #{paren(e, ADD + 1)}", ADD)
        when Type::BOOL then Exp.new("#{paren(e, COND + 1)} ? \"true\" : \"false\"", COND)
        when Type::NIL then Exp.new('"nil"', ATOM)
        else
          if Type.array?(t)
            elem = Type.elem(t)
            return Exp.new('"[]"', ATOM) if elem.empty?
            inner = inspect_of(elem, Exp.new("$_", ATOM), node)
            items = inner.code == "$_" ? deref(e) : "map { #{inner.code} } #{deref(e)}"
            return Exp.new("\"[\" . join(\", \", #{items}) . \"]\"", ADD)
          end
          if Type.hash?(t)
            return hash_inspect(t, e, node)
          end
          return obj_method(t, e, :inspect, node) if Type.obj?(t)
          return e if t == Type::CLS
          fail!("inspect of #{Type.show(t)}", node)
        end
      end

      # p x: the inspect form of each argument on its own line.
      def p_stmt(node)
        as = args(node)
        parts = as.map { |a| inspect_of(type(a), expr(a), a).code }
        return "1;" if parts.empty?
        "print " + parts.map { |c| "#{c}, \"\\n\"" }.join(", ") + ";"
      end

      # puts of an array: one line per element (nothing at all when empty).
      def puts_array(a)
        elem = Type.elem(type(a))
        elem = Type::INT if elem.empty? # never given an element: always empty
        fail!("puts of nested arrays", a) if Type.array?(elem)
        src = list_of(a)
        line = if elem == Type::STR || elem == Type::PL
                 "#{helper(:rb_line)}($_)"
               else
                 shown = with_alias({}) { to_s_of_value(elem, Exp.new("$_", ATOM), a) }
                 shown.code == "$_" ? "\"$_\\n\"" : "#{paren(shown, ADD + 1)} . \"\\n\""
               end
        Exp.new("map { #{line} } #{src}", LOW)
      end
    end
  end
end

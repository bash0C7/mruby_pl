module Ppism
  module RubyToPerl
    # Whole-program type inference. Variables are flow-insensitive per scope
    # (program, def, block): a variable's type is the join of everything
    # assigned to it. A def's parameters take the join of the arguments at
    # every call, its result the join of its returns and its last value.
    # Passes repeat until nothing changes, because a call can come before
    # the def it reaches and recursion feeds a result back into itself.
    class Types
      MAX_PASSES = 50

      attr_reader :methods, :classes

      def initialize(program)
        @program = program
        @vars = {}.compare_by_identity
        @node_types = {}.compare_by_identity
        @methods = {}
        @procs = []
        @classes = {}
        builtin_classes
      end

      def infer
        collect_defs(@program.statements)
        MAX_PASSES.times do
          @changed = false
          @scopes = [@program]
          @def_stack = []
          @class_stack = []
          @rescue_depth = 0
          @seen_classes = []
          type(@program.statements)
          return self unless @changed
        end
        raise Unsupported, "types did not settle after #{MAX_PASSES} passes"
      end

      # The type recorded for a node in the last pass.
      def [](node) = @node_types[node] || Type::NONE

      def var(scope, name)
        return Type::PL if scope == :globals && name == :$ppism_topic
        n = @narrow && @narrow.reverse.find { |s, v, _| s.equal?(scope) && v == name }
        return n[2] if n
        (@vars[scope] ||= {})[name] || Type::NONE
      end

      def user_method?(name) = @methods.key?(name)

      private

      def collect_defs(stmts)
        stmts.body.each do |n|
          collect_class(n) if n.is_a?(Prism::ClassNode)
          next unless n.is_a?(Prism::DefNode)
          raise Unsupported.new("def with a receiver (def self.x)", n) if n.receiver
          @methods[n.name] = new_method(n, nil, :top)
        end
      end

      def record(node, t)
        @node_types[node] = t
      end

      def join_var(scope, name, t)
        table = (@vars[scope] ||= {})
        old = table[name] || Type::NONE
        joined = Type.join(old, t)
        return old if joined == old
        @changed = true
        table[name] = joined
      end

      def join_ret(m, t)
        joined = Type.join(m[:ret], t)
        return if joined == m[:ret]
        @changed = true
        m[:ret] = joined
      end

      def scope_at(depth) = @scopes[-1 - depth]

      def type(node)
        return Type::NIL if node.nil?
        record(node, compute(node))
      end

      def compute(node)
        case node
        when Prism::StatementsNode
          last = Type::NIL
          node.body.each { |s| last = type(s) }
          last
        when Prism::ParenthesesNode then type(node.body)
        when Prism::IntegerNode then Type::INT
        when Prism::FloatNode then Type::FLOAT
        when Prism::StringNode, Prism::XStringNode then Type::STR
        when Prism::InterpolatedStringNode
          node.parts.each { |p| type(p) }
          Type::STR
        when Prism::EmbeddedStatementsNode then type(node.statements)
        when Prism::SymbolNode then Type::SYM
        when Prism::TrueNode, Prism::FalseNode then Type::BOOL
        when Prism::NilNode then Type::NIL
        when Prism::ArrayNode
          Type.array(node.elements.reduce(Type::NONE) { |t, e| Type.join(t, type(e)) })
        when Prism::HashNode
          k = Type::NONE
          v = Type::NONE
          node.elements.each do |a|
            raise Unsupported.new("**splat in a hash", node) unless a.is_a?(Prism::AssocNode)
            k = Type.join(k, type(a.key))
            v = Type.join(v, type(a.value))
          end
          Type.hash(k, v)
        when Prism::RangeNode
          type(node.left)
          type(node.right)
          Type::RANGE
        when Prism::GlobalVariableReadNode then var(:globals, node.name)
        when Prism::GlobalVariableWriteNode then join_var(:globals, node.name, type(node.value))
        when Prism::GlobalVariableOperatorWriteNode
          rhs = type(node.value)
          join_var(:globals, node.name, binop_type(node, node.binary_operator, var(:globals, node.name), rhs))
        when Prism::LocalVariableReadNode then var(scope_at(node.depth), node.name)
        when Prism::LocalVariableWriteNode
          join_var(scope_at(node.depth), node.name, type(node.value))
        when Prism::LocalVariableOperatorWriteNode
          cur = var(scope_at(node.depth), node.name)
          rhs = type(node.value)
          join_var(scope_at(node.depth), node.name, binop_type(node, node.binary_operator, cur, rhs))
        when Prism::LocalVariableOrWriteNode, Prism::LocalVariableAndWriteNode
          join_var(scope_at(node.depth), node.name, type(node.value))
        when Prism::MultiWriteNode then multi_write(node)
        when Prism::LocalVariableTargetNode then var(scope_at(node.depth), node.name)
        when Prism::AndNode
          l = type(node.left)
          r = type(node.right)
          falsy = l.include?(:nil) ? Type::NIL : Type::NONE
          falsy = Type.join(falsy, Type::BOOL) if l.include?(:bool)
          Type.join(falsy, r)
        when Prism::OrNode
          l = type(node.left)
          Type.join(Type.without_nil(l), type(node.right))
        when Prism::IfNode, Prism::UnlessNode
          type(node.predicate)
          a = type(node.statements)
          b = node.is_a?(Prism::IfNode) ? node.subsequent : node.else_clause
          Type.join(a, b ? type(b) : Type::NIL)
        when Prism::ElseNode then type(node.statements)
        when Prism::WhileNode, Prism::UntilNode
          type(node.predicate)
          type(node.statements)
          endless = node.is_a?(Prism::WhileNode) && node.predicate.is_a?(Prism::TrueNode) && !breaks?(node.statements)
          endless ? Type::NONE : Type::NIL
        when Prism::CaseNode
          type(node.predicate)
          t = Type::NONE
          node.conditions.each do |w|
            w.conditions.each { |c| type(c) }
            t = Type.join(t, type(w.statements))
          end
          Type.join(t, node.else_clause ? type(node.else_clause) : Type::NIL)
        when Prism::BreakNode, Prism::NextNode
          type(node.arguments) if node.arguments
          Type::NONE
        when Prism::ReturnNode
          raise Unsupported.new("return outside a def", node) if @def_stack.empty?
          v = node.arguments ? return_value_type(node.arguments) : Type::NIL
          v = Type::PL if @def_stack.last[:perl]
          join_ret(@def_stack.last, v)
          Type::NONE
        when Prism::DefNode then define(node)
        when Prism::CallNode then call(node)
        when Prism::ArgumentsNode
          node.arguments.reduce(Type::NONE) { |_, a| type(a) }
        when Prism::SplatNode then type(node.expression)
        when Prism::IndexOperatorWriteNode
          rt = type(node.receiver)
          kt = arg_nodes(node).map { |a| type(a) }[0] || Type::NONE
          v = type(node.value)
          cur = Type.array?(rt) ? Type.elem(rt) : Type.hash_value(rt)
          res = binop_type(node, node.binary_operator, Type.without_nil(cur), v)
          widen_index(node.receiver, rt, res, kt)
          res
        when Prism::IndexOrWriteNode
          rt = type(node.receiver)
          kt = arg_nodes(node).map { |a| type(a) }[0] || Type::NONE
          v = type(node.value)
          widen_index(node.receiver, rt, v, kt)
          Type.join(Type.without_nil(Type.hash?(rt) ? Type.hash_value(rt) : Type.elem(rt)), v)
        else
          compute_more(node)
        end
      end

      def breaks?(node)
        return false if node.nil?
        return true if node.is_a?(Prism::BreakNode)
        node.compact_child_nodes.any? { |c| breaks?(c) }
      end

      def return_value_type(args)
        raise Unsupported.new("returning several values", args) if args.arguments.size > 1
        type(args.arguments[0])
      end

      def multi_write(node)
        raise Unsupported.new("splat in a multiple assignment", node) unless node.rights.empty?
        rest = node.rest
        if rest
          ok = rest.is_a?(Prism::SplatNode) && rest.expression.is_a?(Prism::LocalVariableTargetNode)
          raise Unsupported.new("this splat in a multiple assignment", node) unless ok
          raise Unsupported.new("a splat from a literal list", node) if node.value.is_a?(Prism::ArrayNode)
        end
        targets = node.lefts
        vt = type(node.value)
        targets.each_with_index do |tgt, i|
          raise Unsupported.new("this multiple-assignment target", tgt) unless tgt.is_a?(Prism::LocalVariableTargetNode)
          t = if node.value.is_a?(Prism::ArrayNode)
                node.value.elements[i] ? self[node.value.elements[i]] : Type::NIL
              else
                Type.join(Type.elem(vt), Type::NIL)
              end
          join_var(scope_at(tgt.depth), tgt.name, t)
          record(tgt, var(scope_at(tgt.depth), tgt.name))
        end
        if rest
          tgt = rest.expression
          join_var(scope_at(tgt.depth), tgt.name, Type.array(Type.elem(vt)))
        end
        vt
      end

      def define(node, m = nil)
        m ||= @methods[node.name]
        raise Unsupported.new("def inside another statement", node) unless m && m[:node].equal?(node)
        params = node.parameters
        if m[:kind] == :top && perl_sub?(node)
          m[:perl] = true
          join_var(node, :_args, Type.array(Type::PL))
          join_ret(m, Type::PL)
        elsif params
          unsupported = params.rest || !params.posts.empty? || !params.keywords.empty? || params.keyword_rest
          raise Unsupported.new("only plain and default parameters", node) if unsupported
          params.optionals.each { |o| join_var(node, o.name, type(o.value)) }
          join_var(node, params.block.name, Type.join(Type.proc(m[:id]), Type::NIL)) if params.block
        end
        @scopes.push(node)
        @def_stack.push(m)
        last = type(node.body)
        join_ret(m, last) unless ends_in_jump?(node.body)
        @def_stack.pop
        @scopes.pop
        Type::SYM
      end

      # def f(*_args): a sub that ppism wrote from Perl. It keeps Perl's
      # calling convention, so its arguments and result are Perl values.
      def perl_sub?(node)
        p = node.parameters
        p && p.requireds.empty? && p.optionals.empty? && p.rest.is_a?(Prism::RestParameterNode) &&
          p.rest.name == :_args && p.posts.empty? && p.keywords.empty? && p.block.nil?
      end

      def ends_in_jump?(body)
        body.is_a?(Prism::StatementsNode) && body.body.last.is_a?(Prism::ReturnNode)
      end

      def param_names(defn)
        p = defn.parameters
        return [] unless p
        p.requireds.map(&:name) + p.optionals.map(&:name)
      end

      def arg_nodes(node) = node.arguments ? node.arguments.arguments : []

      def call(node)
        recv = node.receiver
        args = arg_nodes(node)
        t = class_call(node)
        return t if t
        if recv.nil? && @methods.key?(node.name) && @methods[node.name][:perl]
          args.each { |a| type(a) }
          return Type::PL
        end
        if runtime?(recv)
          args.each { |a| type(a) }
          visit_block(node.block, []) if node.block.is_a?(Prism::BlockNode)
          return RUNTIME_TYPES.fetch(node.name) { raise Unsupported.new("Ppism::Runtime.#{node.name}", node) }
        end
        if recv.nil? && @methods.key?(node.name)
          return invoke(node, [@methods[node.name]], args.map { |a| type(a) })
        end
        if recv.is_a?(Prism::ConstantReadNode) && recv.name == :Math
          raise Unsupported.new("Math.#{node.name}", node) unless node.name == :sqrt
          args.each { |a| type(a) }
          return Type::FLOAT
        end
        if recv.is_a?(Prism::ConstantReadNode) && recv.name == :Hash && node.name == :new
          raise Unsupported.new("Hash.new with a block", node) if node.block
          return Type.hash(Type::NONE, args[0] ? type(args[0]) : Type::NONE)
        end
        rt = recv ? type(recv) : nil
        # A method on something that may be nil only works when it is not
        # (Ruby raises NoMethodError otherwise), so the nil is dropped.
        rt = Type.without_nil(rt) if rt && Type.nullable?(rt) && !NIL_AWARE.include?(node.name)
        return Type::BOOL if rt && node.name == :nil?
        at = args.map { |a| type(a) }
        if node.block.is_a?(Prism::BlockNode)
          return block_call(node, rt, at)
        end
        return proc_each(node, rt) if node.block
        recv ? method_type(node, rt, at) : function_type(node, at)
      end

      NIL_AWARE = %i[nil? == != to_s inspect !].freeze

      # The Ppism::Runtime functions that ppism's Ruby calls, by result.
      RUNTIME_TYPES = {
        print: Type::NIL, printf: Type::NIL, push: Type::NIL, unshift: Type::NIL, set_elem: Type::NIL,
        each_topic: Type::NIL,
        truthy?: Type::BOOL, num_eq: Type::BOOL, num_ne: Type::BOOL, num_lt: Type::BOOL, num_gt: Type::BOOL,
        num_le: Type::BOOL, num_ge: Type::BOOL, str_eq: Type::BOOL, str_ne: Type::BOOL, str_lt: Type::BOOL,
        str_gt: Type::BOOL, str_le: Type::BOOL, str_ge: Type::BOOL,
        list_of: Type.array(Type::PL), flatten_list: Type.array(Type::PL), sort: Type.array(Type::PL),
        list_ret: Type.array(Type::PL),
        join: Type::STR, concat: Type::STR, repeat: Type::STR, interp_array: Type::STR,
        str: Type::PL, add: Type::PL, sub: Type::PL, mul: Type::PL, div: Type::PL, mod: Type::PL, pow: Type::PL,
        scalar_of: Type::PL, bool_val: Type::PL, hget: Type::PL, length: Type::PL, str_cmp: Type::PL,
        num_cmp: Type::PL, hash_from: Type.hash(Type::PL, Type::PL)
      }.freeze

      def runtime?(recv)
        recv.is_a?(Prism::ConstantPathNode) && recv.slice == "Ppism::Runtime"
      end

      def function_type(node, at)
        case node.name
        when :puts, :print then Type::NIL
        when :p then at.size == 1 ? at[0] : Type::NIL
        when :format, :sprintf then Type::STR
        when :printf then Type::NIL
        else
          raise Unsupported.new("unknown method #{node.name}", node)
        end
      end

      def method_type(node, rt, at)
        name = node.name
        return Type::NONE if rt.empty?
        if rt == Type::PL || (Type.numeric?(rt) && at[0] == Type::PL)
          case name
          when :+, :-, :*, :/, :%, :**, :-@ then return Type::PL
          when :<, :>, :<=, :>=, :==, :!= then return Type::BOOL
          when :nil? then return Type::BOOL
          end
        end
        if Type.numeric?(rt)
          case name
          when :+, :-, :*, :/, :%, :** then return binop_type(node, name, rt, at[0])
          when :-@, :+@, :abs then return rt
          when :odd?, :even?, :zero?, :positive?, :negative? then return Type::BOOL
          when :<, :>, :<=, :>=, :==, :!= then return Type::BOOL
          when :<=> then return Type::INT
          when :to_s, :chr then return Type::STR
          when :to_i, :floor, :ceil then return Type::INT
          when :round
            raise Unsupported.new("round with digits", node) unless at.empty?
            return Type::INT
          when :to_f, :fdiv then return Type::FLOAT
          when :between? then return Type::BOOL
          when :divmod
            return Type.array(binop_type(node, :/, rt, at[0]))
          end
        end
        if Type.stringy?(rt)
          case name
          when :+ then return binop_type(node, name, rt, at[0])
          when :* then return Type::STR
          when :<< then return rt
          when :==, :!=, :<, :>, :<=, :>= then return Type::BOOL
          when :<=> then return Type::INT
          when :to_s, :upcase, :downcase, :capitalize, :reverse, :strip, :lstrip, :rstrip, :chomp,
               :[], :ljust, :rjust, :center
            return Type::STR
          when :to_sym then return Type::SYM
          when :size, :length, :to_i, :ord then return Type::INT
          when :to_f then return Type::FLOAT
          when :include?, :start_with?, :end_with?, :empty? then return Type::BOOL
          when :split, :chars then return Type.array(Type::STR)
          end
        end
        if Type.array?(rt)
          t = array_type(node, rt, at)
          return t if t
        end
        if Type.hash?(rt)
          t = hash_type(node, rt, at)
          return t if t
        end
        if rt == Type::RANGE
          case name
          when :to_a then return Type.array(Type::INT)
          when :sum, :min, :max, :first, :last, :reduce, :inject then return Type::INT
          when :include?, :cover? then return Type::BOOL
          when :size, :count then return Type::INT
          end
        end
        case name
        when :! then return Type::BOOL
        when :==, :!= then return Type::BOOL
        when :inspect then return Type::STR
        end
        raise Unsupported.new("#{Type.show(rt)}##{name} is not supported", node)
      end

      # Mutating an array or hash held in a variable (or in an element of
      # one) widens that variable's type.
      def widen(recv, t)
        case recv
        when Prism::LocalVariableReadNode
          join_var(scope_at(recv.depth), recv.name, t)
        when Prism::InstanceVariableReadNode
          join_var(ivar_scope(recv), recv.name, t)
        when Prism::CallNode
          return unless recv.name == :[] && recv.receiver
          outer = self[recv.receiver]
          key = recv.arguments ? self[recv.arguments.arguments[0]] : Type::NONE
          if Type.array?(outer)
            widen(recv.receiver, Type.array(t))
          elsif Type.hash?(outer)
            widen(recv.receiver, Type.hash(key, t))
          end
        end
      end

      def widen_index(recv, rt, v, key = Type::NONE)
        if Type.array?(rt)
          widen(recv, Type.array(v))
        elsif Type.hash?(rt)
          widen(recv, Type.hash(key, v))
        end
      end

      def hash_type(node, rt, at)
        key = Type.hash_key(rt)
        value = Type.hash_value(rt)
        case node.name
        when :[] then Type.join(value, Type::NIL)
        when :[]=
          widen(node.receiver, Type.hash(at[0], at[1]))
          at[1]
        when :fetch then at[1] ? Type.join(value, at[1]) : value
        when :size, :length, :count then Type::INT
        when :empty?, :key?, :has_key?, :include?, :member? then Type::BOOL
        when :delete then Type.join(value, Type::NIL)
        when :keys then Type.array(key)
        when :values then Type.array(value)
        when :inspect, :to_s then Type::STR
        end
      end

      def array_type(node, rt, at)
        elem = Type.elem(rt)
        recv = node.receiver
        case node.name
        when :size, :length, :count then Type::INT
        when :empty?, :include? then Type::BOOL
        when :[] then Type.join(elem, Type::NIL)
        when :first, :last, :pop, :shift, :min, :max, :sum, :reduce, :inject then elem
        when :push, :<<, :unshift
          widen(recv, Type.array(at.reduce(Type::NONE) { |a, b| Type.join(a, b) }))
          type(recv)
        when :[]=
          widen(recv, Type.array(at[1]))
          at[1]
        when :join, :inspect, :to_s then Type::STR
        when :sort, :reverse, :dup, :uniq, :to_a then rt
        when :+ then Type.join(rt, at[0])
        end
      end

      def block_call(node, rt, at)
        block = node.block
        if node.receiver.nil? && node.name == :loop
          visit_block(block, [])
          return Type::NIL
        end
        name = node.name
        # Not known yet (a def's parameter before any call is typed).
        if rt && rt.empty?
          visit_block(block, block_param_names(block).map { Type::NONE })
          return Type::NONE
        end
        if rt && (Type.array?(rt) || rt == Type::RANGE)
          elem = rt == Type::RANGE ? Type::INT : Type.elem(rt)
          case name
          when :each
            visit_block(block, [elem])
            return rt
          when :each_with_index
            visit_block(block, [elem, Type::INT])
            return rt
          when :map, :collect then return Type.array(visit_block(block, [elem]))
          when :map!, :collect!
            widen(node.receiver, Type.array(visit_block(block, [elem])))
            return rt
          when :select, :filter, :reject
            visit_block(block, [elem])
            return Type.array(elem)
          when :count
            visit_block(block, [elem])
            return Type::INT
          when :any?, :all?, :none?
            visit_block(block, [elem])
            return Type::BOOL
          when :sum then return visit_block(block, [elem])
          when :sort_by, :max_by, :min_by
            visit_block(block, [elem])
            return name == :sort_by ? Type.array(elem) : elem
          when :inject, :reduce
            acc = at[0] || elem
            acc = Type.join(acc, visit_block(block, [acc, elem]))
            visit_block(block, [acc, elem])
            return acc
          end
        end
        if rt && Type.hash?(rt) && name == :each
          visit_block(block, [Type.hash_key(rt), Type.hash_value(rt)])
          return rt
        end
        if rt == Type::INT && %i[times upto downto step].include?(name)
          visit_block(block, [Type::INT])
          return Type::INT
        end
        raise Unsupported.new("a block on #{name}", node)
      end

      # Types the block's body with its parameters bound to param_types;
      # returns the type of the body's last value.
      def visit_block(block, param_types)
        names = block_param_names(block)
        names.each_with_index { |n, i| join_var(block, n, param_types[i] || Type::NIL) }
        @scopes.push(block)
        t = type(block.body)
        @scopes.pop
        t
      end

      def block_param_names(block)
        params = block.parameters
        return [] unless params
        if params.is_a?(Prism::BlockParametersNode)
          inner = params.parameters
          return [] unless inner
          ok = inner.optionals.empty? && inner.rest.nil? && inner.posts.empty? && inner.keywords.empty?
          raise Unsupported.new("only plain block parameters", block) unless ok
          return inner.requireds.map do |r|
            raise Unsupported.new("destructuring block parameters", block) unless r.respond_to?(:name)
            r.name
          end
        end
        raise Unsupported.new("numbered or it block parameters", block)
      end

      # The result of an arithmetic operator; also used for x op= y.
      def binop_type(node, op, l, r)
        # nil in an operand only means Ruby would raise there.
        l = Type.without_nil(l) if Type.nullable?(l)
        r = Type.without_nil(r) if Type.nullable?(r)
        return Type::NONE if l.empty? || r.empty?
        if Type.numeric?(l) && Type.numeric?(r)
          t = Type::NONE
          t = Type.join(t, Type::INT) if l.include?(:int) && r.include?(:int)
          t = Type.join(t, Type::FLOAT) if l.include?(:float) || r.include?(:float)
          return t
        end
        if Type.stringy?(l) && op == :+ && r == Type::STR && l == Type::STR
          return Type::STR
        end
        if l == Type::STR && op == :* && r == Type::INT
          return Type::STR
        end
        raise Unsupported.new("#{Type.show(l)} #{op} #{Type.show(r)} is not supported", node)
      end
    end
  end
end

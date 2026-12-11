module Ppism
  module RubyToPerl
    # Classes, exceptions and methods that take a block. A class is a Hash
    # (name, parent, its instance and class methods, attrs); instance
    # variables are typed per hierarchy, under the root class. A method is
    # a Hash too: besides its def and result it keeps the types its yields
    # pass (yield_args) and what the blocks given to it return (block_ret).
    class Types
      # Ruby's exception classes the Perl side defines (Prelude rb_exception).
      BUILTIN_EXCEPTIONS = [
        [:StandardError, nil], [:RuntimeError, :StandardError], [:ArgumentError, :StandardError],
        [:TypeError, :StandardError], [:ZeroDivisionError, :StandardError], [:IndexError, :StandardError],
        [:KeyError, :IndexError], [:RangeError, :StandardError], [:NameError, :StandardError]
      ].freeze

      # Perl names a class must not take: packages the Perl already uses.
      RESERVED_PACKAGES = %i[main RbHash List POSIX CORE UNIVERSAL SUPER].freeze

      # Method names Perl gives a meaning of its own (new is the
      # constructor the Perl class already has).
      PERL_OWNED = %i[new isa can DOES VERSION DESTROY AUTOLOAD import unimport].freeze

      def exception_class?(info)
        while info
          return true if info[:name] == :StandardError
          info = info[:parent]
        end
        false
      end

      def user_classes = @classes.values.reject { |c| c[:builtin] }

      # Every method a call may reach when the receiver is of class info
      # (or a subclass of it): the one it inherits and the overrides below.
      def candidates(info, name, singleton = false)
        table = singleton ? :smethods : :methods
        found = []
        m = find_method(info, name, singleton)
        found << m if m
        descendants(info).each do |c|
          d = c[table][name]
          found << d if d && !found.include?(d)
        end
        found
      end

      def find_method(info, name, singleton = false)
        table = singleton ? :smethods : :methods
        while info
          return info[table][name] if info[table].key?(name)
          info = info[:parent]
        end
        nil
      end

      def descendants(info)
        user_classes.select do |c|
          p = c[:parent]
          p = p[:parent] while p && !p.equal?(info)
          !p.nil?
        end
      end

      def root(info)
        info = info[:parent] while info[:parent]
        info
      end

      private

      def builtin_classes
        BUILTIN_EXCEPTIONS.each do |name, parent|
          info = new_class(name, nil, parent && @classes[parent])
          info[:builtin] = true
          if parent.nil?
            info[:methods][:message] = { builtin: Type::STR, owner: info }
            info[:methods][:to_s] = { builtin: Type::STR, owner: info }
            info[:methods][:initialize] = { builtin: :exception_init, owner: info }
          end
        end
      end

      def new_class(name, node, parent)
        @classes[name] = { name: name, node: node, parent: parent, methods: {}, smethods: {}, builtin: false }
      end

      def new_method(node, owner, kind)
        m = { node: node, ret: Type::NONE, called: false, owner: owner, kind: kind, id: @procs.size,
              yield_args: [], block_ret: Type::NONE, block: takes_block?(node) }
        @procs << m
        m
      end

      # yield, block_given? or a &block parameter: the method gets a block slot.
      def takes_block?(defn)
        return true if defn.parameters && defn.parameters.block
        uses_block?(defn.body)
      end

      def uses_block?(node)
        return false if node.nil? || node.is_a?(Prism::DefNode)
        return true if node.is_a?(Prism::YieldNode)
        return true if node.is_a?(Prism::CallNode) && node.receiver.nil? && node.name == :block_given?
        node.compact_child_nodes.any? { |c| uses_block?(c) }
      end

      def collect_class(node)
        path = node.constant_path
        raise Unsupported.new("a class with a path (A::B)", node) unless path.is_a?(Prism::ConstantReadNode)
        name = path.name
        raise Unsupported.new("reopening class #{name}", node) if @classes.key?(name)
        raise Unsupported.new("a class named #{name}", node) if RESERVED_PACKAGES.include?(name)
        parent = nil
        if node.superclass
          sc = node.superclass
          ok = sc.is_a?(Prism::ConstantReadNode) && @classes.key?(sc.name)
          raise Unsupported.new("superclass #{sc.slice}", sc) unless ok
          parent = @classes[sc.name]
        end
        info = new_class(name, node, parent)
        stmts = node.body ? node.body.body : []
        stmts.each do |s|
          case s
          when Prism::DefNode
            singleton = s.receiver.is_a?(Prism::SelfNode)
            raise Unsupported.new("def with this receiver", s) if s.receiver && !singleton
            table = singleton ? :smethods : :methods
            raise Unsupported.new("defining #{s.name} twice", s) if info[table].key?(s.name)
            raise Unsupported.new("a method named #{s.name}", s) if PERL_OWNED.include?(s.name)
            info[table][s.name] = new_method(s, info, singleton ? :singleton : :instance)
          when Prism::CallNode
            # private / public with no arguments only matter to calls Ruby
            # would refuse, which a working program does not make.
            next if %i[private public protected].include?(s.name) && s.receiver.nil? && s.arguments.nil? && s.block.nil?
            collect_attr(info, s)
          else
            raise Unsupported.new("#{s.type.to_s.sub(/_node\z/, "")} in a class body", s)
          end
        end
        clash = info[:smethods].keys & info[:methods].keys
        raise Unsupported.new("#{clash[0]} as both a class and an instance method", node) unless clash.empty?
      end

      def collect_attr(info, call)
        kinds = { attr_reader: [:reader], attr_writer: [:writer], attr_accessor: %i[reader writer] }
        ok = call.receiver.nil? && kinds.key?(call.name) && call.block.nil? && call.arguments &&
             call.arguments.arguments.all? { |a| a.is_a?(Prism::SymbolNode) }
        raise Unsupported.new("#{call.name} in a class body", call) unless ok
        call.arguments.arguments.each do |a|
          ivar = :"@#{a.unescaped}"
          kinds[call.name].each do |k|
            mname = k == :reader ? a.unescaped.to_sym : :"#{a.unescaped}="
            raise Unsupported.new("defining #{mname} twice", a) if info[:methods].key?(mname)
            info[:methods][mname] = { attr: k, ivar: ivar, owner: info }
          end
        end
      end

      def current_class = @class_stack.last

      # The method being typed, when it is a method of a class.
      def current_method = @def_stack.last

      def ivar_scope(node)
        ctx = current_class
        ok = ctx && current_method && current_method[:kind] == :instance
        raise Unsupported.new("an instance variable outside an instance method", node) unless ok
        root(ctx)
      end

      def self_type(node)
        ctx = current_class
        m = current_method
        raise Unsupported.new("self outside an instance method", node) unless ctx && m && m[:kind] == :instance
        Type.obj(ctx[:name])
      end

      def compute_more(node)
        case node
        when Prism::ClassNode then class_body(node)
        when Prism::InstanceVariableReadNode then var(ivar_scope(node), node.name)
        when Prism::InstanceVariableWriteNode then join_var(ivar_scope(node), node.name, type(node.value))
        when Prism::InstanceVariableOperatorWriteNode
          scope = ivar_scope(node)
          rhs = type(node.value)
          join_var(scope, node.name, binop_type(node, node.binary_operator, var(scope, node.name), rhs))
        when Prism::InstanceVariableOrWriteNode
          join_var(ivar_scope(node), node.name, type(node.value))
        when Prism::SelfNode then self_type(node)
        when Prism::ConstantReadNode
          raise Unsupported.new("constant #{node.name}", node) unless @classes.key?(node.name)
          class_ref(node, node.name)
          Type::CLS
        when Prism::BeginNode then begin_type(node)
        when Prism::RescueModifierNode
          a = type(node.expression)
          Type.join(a, type(node.rescue_expression))
        when Prism::RetryNode
          raise Unsupported.new("retry outside rescue", node) if @rescue_depth.zero?
          Type::NONE
        when Prism::YieldNode
          m = block_owner(node)
          yield_to(m, arg_nodes(node).map { |a| type(a) })
          m[:block_ret]
        when Prism::SuperNode, Prism::ForwardingSuperNode then super_type(node)
        when Prism::CallOperatorWriteNode
          rt = type(node.receiver)
          ok = Type.obj?(rt) && (node.receiver.is_a?(Prism::LocalVariableReadNode) || node.receiver.is_a?(Prism::SelfNode))
          raise Unsupported.new("#{node.write_name} with #{node.binary_operator}= here", node) unless ok
          cur = obj_call(node, rt, node.read_name, [])
          res = binop_type(node, node.binary_operator, cur, type(node.value))
          obj_call(node, rt, node.write_name, [res])
          res
        else
          raise Unsupported.new("#{node.type.to_s.sub(/_node\z/, "")} is not supported", node)
        end
      end

      # Top-level code runs in order: a class is there only after its
      # class statement (Perl's package is there from the start).
      def class_ref(node, name)
        info = @classes[name]
        return info unless info && !info[:builtin] && @def_stack.empty? && @class_stack.empty?
        raise Unsupported.new("#{name} used before its class statement", node) unless @seen_classes.include?(name)
        info
      end

      def class_body(node)
        info = @classes[node.name]
        raise Unsupported.new("class inside another statement", node) unless info && info[:node].equal?(node) && @def_stack.empty?
        @seen_classes << node.name
        @class_stack.push(info)
        node.body.body.each do |s|
          next unless s.is_a?(Prism::DefNode)
          define(s, s.receiver ? info[:smethods][s.name] : info[:methods][s.name])
        end if node.body
        @class_stack.pop
        Type::NIL
      end

      def block_owner(node)
        m = current_method
        raise Unsupported.new("yield outside a def", node) unless m && m[:block]
        m
      end

      def yield_to(m, at)
        at.each_with_index do |t, i|
          joined = Type.join(m[:yield_args][i] || Type::NONE, t)
          next if joined == m[:yield_args][i]
          @changed = true
          m[:yield_args][i] = joined
        end
      end

      def join_block_ret(m, t)
        joined = Type.join(m[:block_ret], t)
        return if joined == m[:block_ret]
        @changed = true
        m[:block_ret] = joined
      end

      # ---- begin / rescue

      def begin_type(node)
        body = type(node.statements)
        result = node.else_clause ? type(node.else_clause) : body
        r = node.rescue_clause
        while r
          classes = rescue_classes(r)
          narrowed = false
          if r.reference
            tgt = r.reference
            raise Unsupported.new("rescue => into this target", tgt) unless tgt.is_a?(Prism::LocalVariableTargetNode)
            t = classes.reduce(Type::NONE) { |a, c| Type.join(a, Type.obj(c[:name])) }
            # nil when nothing was raised, as the variable is still read.
            join_var(scope_at(tgt.depth), tgt.name, Type.join(t, Type::NIL))
            # Each clause names its own classes: one e serves several clauses.
            unless assigns?(r.statements, tgt.name)
              (@narrow ||= []).push([scope_at(tgt.depth), tgt.name, t])
              narrowed = true
            end
          end
          @rescue_depth += 1
          result = Type.join(result, type(r.statements))
          @rescue_depth -= 1
          @narrow.pop if narrowed
          r = r.subsequent
        end
        type(node.ensure_clause.statements) if node.ensure_clause
        result
      end

      def assigns?(node, name)
        return false if node.nil?
        writes = [Prism::LocalVariableWriteNode, Prism::LocalVariableOperatorWriteNode, Prism::LocalVariableOrWriteNode,
                  Prism::LocalVariableAndWriteNode, Prism::LocalVariableTargetNode]
        return true if writes.any? { |k| node.is_a?(k) } && node.name == name
        node.compact_child_nodes.any? { |c| assigns?(c, name) }
      end

      def rescue_classes(r)
        return [@classes[:StandardError]] if r.exceptions.empty?
        r.exceptions.map do |e|
          ok = e.is_a?(Prism::ConstantReadNode) && @classes.key?(e.name) && exception_class?(@classes[e.name])
          raise Unsupported.new("rescue #{e.slice}", e) unless ok
          class_ref(e, e.name)
          record(e, Type::CLS)
          @classes[e.name]
        end
      end

      # raise "msg" / raise Klass / raise Klass, "msg" / raise obj / raise
      def raise_type(node)
        as = arg_nodes(node)
        raise Unsupported.new("raise with a block", node) if node.block
        if as.empty?
          raise Unsupported.new("raise with nothing to re-raise", node) if @rescue_depth.zero?
          return Type::NONE
        end
        raise Unsupported.new("raise with #{as.size} arguments", node) if as.size > 2
        first = as[0]
        if first.is_a?(Prism::ConstantReadNode)
          info = class_ref(first, first.name)
          raise Unsupported.new("raise #{first.slice}", first) unless info && exception_class?(info)
          record(first, Type::CLS)
          new_object(node, info, as.drop(1).map { |a| type(a) })
          return Type::NONE
        end
        raise Unsupported.new("raise with a class that is not a constant", node) if as.size == 2
        t = type(first)
        return Type::NONE if t == Type::STR
        ok = Type.obj?(t) && Type.classes(t).all? { |c| exception_class?(@classes[c]) }
        raise Unsupported.new("raise of #{Type.show(t)}", node) unless ok
        Type::NONE
      end

      # Klass.new(args): the args go to initialize, wherever it is.
      def new_object(node, info, at, singleton_self = false)
        cands = singleton_self ? [info, *descendants(info)].map { |c| find_method(c, :initialize) }.compact.uniq : [find_method(info, :initialize)].compact
        if cands.empty?
          raise Unsupported.new("wrong number of arguments to #{info[:name]}.new", node) unless at.empty?
        else
          invoke(node, cands, at, block: false)
        end
        Type.obj(info[:name])
      end

      def super_type(node)
        m = current_method
        raise Unsupported.new("super outside a method of a class", node) unless m && m[:owner]
        raise Unsupported.new("super with a block", node) if node.block
        parent = m[:owner][:parent]
        target = parent && find_method(parent, m[:node].name, m[:kind] == :singleton)
        raise Unsupported.new("super with no method above", node) unless target
        raise Unsupported.new("super to a method that takes a block", node) if target[:block]
        at = if node.is_a?(Prism::ForwardingSuperNode)
               param_names(m[:node]).map { |n| var(m[:node], n) }
             else
               arg_nodes(node).map { |a| type(a) }
             end
        invoke(node, [target], at, block: false)
      end

      # The type of a call to one of cands (methods of user classes, attrs
      # or top-level defs), with the argument types joined into them.
      def invoke(node, cands, at, block: true)
        ret = Type::NONE
        cands.each do |m|
          if m[:attr] == :reader
            raise Unsupported.new("arguments to the reader #{node.name}", node) unless at.empty?
            ret = Type.join(ret, var(root(m[:owner]), m[:ivar]))
          elsif m[:attr] == :writer
            raise Unsupported.new("wrong number of arguments to #{node.name}", node) unless at.size == 1
            join_var(root(m[:owner]), m[:ivar], at[0])
            ret = Type.join(ret, at[0])
          elsif m[:builtin] == :exception_init
            ok = at.size <= 1 && (at.empty? || (at[0] - [:str, :int, :nil]).empty?)
            raise Unsupported.new("this exception message", node) unless ok
            ret = Type.join(ret, Type::NIL)
          elsif m[:builtin]
            raise Unsupported.new("arguments to #{node.name}", node) unless at.empty?
            ret = Type.join(ret, m[:builtin])
          else
            defn = m[:node]
            names = param_names(defn)
            if at.size > names.size || at.size < (defn.parameters ? defn.parameters.requireds.size : 0)
              raise Unsupported.new("wrong number of arguments to #{node.name}", node)
            end
            at.each_with_index { |t, i| join_var(defn, names[i], t) }
            pass_block(node, m) if block
            ret = Type.join(ret, m[:ret])
          end
        end
        if block && node.respond_to?(:block) && node.block && cands.none? { |m| m[:block] }
          raise Unsupported.new("a block to #{node.name}, which does not yield", node)
        end
        ret
      end

      def pass_block(node, m)
        blk = node.respond_to?(:block) ? node.block : nil
        return unless m[:block] && blk
        if blk.is_a?(Prism::BlockNode)
          names = block_param_names(blk)
          if names.size > 1 && m[:yield_args].size == 1 && Type.array?(m[:yield_args][0])
            raise Unsupported.new("a block that would take an array apart", blk)
          end
          # Until a yield is typed, the block's parameters are unknown, not nil.
          given = names.each_index.map { |i| m[:yield_args][i] || (m[:yield_args].empty? ? Type::NONE : Type::NIL) }
          join_block_ret(m, visit_block(blk, given))
        else
          other = proc_owner(blk.expression)
          # What m yields reaches the blocks given to other, and back.
          yield_to(other, m[:yield_args])
          join_block_ret(m, other[:block_ret])
        end
      end

      def proc_owner(expr)
        t = expr ? Type.without_nil(type(expr)) : Type::NONE
        raise Unsupported.new("& with something that is not a block parameter", expr) unless Type.proc?(t)
        @procs[t[0][1]]
      end

      # list.each(&block)
      def proc_each(node, rt)
        blk = node.block
        return Type::NONE if rt.empty?
        ok = node.name == :each && (Type.array?(rt) || rt == Type::RANGE) && blk.is_a?(Prism::BlockArgumentNode)
        raise Unsupported.new("passing a block with &", node) unless ok
        m = proc_owner(blk.expression)
        yield_to(m, [rt == Type::RANGE ? Type::INT : Type.elem(rt)])
        rt
      end

      # Calls that involve classes, blocks or exceptions; nil for the rest.
      def class_call(node)
        recv = node.receiver
        args = arg_nodes(node)
        name = node.name
        if recv.nil?
          case name
          when :raise then return raise_type(node)
          when :block_given?
            block_owner(node)
            return Type::BOOL
          end
          return self_call(node, args) if current_class && current_method
          return nil
        end
        return self_call(node, args) if recv.is_a?(Prism::SelfNode)
        return nil if recv.is_a?(Prism::ConstantPathNode)
        return nil if recv.is_a?(Prism::ConstantReadNode) && !@classes.key?(recv.name)
        if recv.is_a?(Prism::ConstantReadNode)
          info = class_ref(recv, recv.name)
          record(recv, Type::CLS)
          at = args.map { |a| type(a) }
          return new_object(node, info, at) if name == :new && !node.block
          cands = candidates(info, name, true)
          raise Unsupported.new("#{recv.name}.#{name}", node) if cands.empty?
          return invoke(node, cands, at)
        end
        rt = type(recv)
        rt = Type.without_nil(rt) if Type.nullable?(rt) && !NIL_AWARE.include?(name)
        if Type.proc?(rt) && name == :call
          m = @procs[rt[0][1]]
          raise Unsupported.new("call with a block", node) if node.block
          yield_to(m, args.map { |a| type(a) })
          return m[:block_ret]
        end
        if rt == Type::CLS
          args.each { |a| type(a) }
          case name
          when :name, :to_s, :inspect then return Type::STR
          when :==, :!= then return Type::BOOL
          end
          raise Unsupported.new("Class##{name}", node)
        end
        return nil unless Type.obj?(rt)
        at = args.map { |a| type(a) }
        obj_builtin(node, name, args) || obj_call(node, rt, name, at)
      end

      # What every object has: class, is_a?, nil?, != from ==.
      def obj_builtin(node, name, args, rt = nil)
        case name
        when :class then return Type::CLS
        when :is_a?, :kind_of?, :instance_of?
          ok = args.size == 1 && args[0].is_a?(Prism::ConstantReadNode) && @classes.key?(args[0].name)
          raise Unsupported.new("#{name} with this argument", node) unless ok
          return Type::BOOL
        when :nil? then return Type::BOOL
        when :!= then return Type.join(obj_call(node, rt || type(node.receiver), :==, args.map { |a| type(a) }), Type::BOOL)
        end
        nil
      end

      def obj_call(node, rt, name, at)
        cands = Type.classes(rt).flat_map { |c| candidates(@classes[c], name) }.uniq
        if cands.empty? || Type.classes(rt).any? { |c| find_method(@classes[c], name).nil? }
          raise Unsupported.new("#{Type.show(rt)}##{name} is not defined", node)
        end
        invoke(node, cands, at)
      end

      # A call with no receiver (or self) inside a class: a method of the
      # class first, then a top-level def.
      def self_call(node, args)
        ctx = current_class
        m = current_method
        name = node.name
        singleton = m && m[:kind] == :singleton
        if ctx && m && m[:owner]
          if m[:kind] == :instance && %i[class is_a? kind_of? instance_of?].include?(name)
            return obj_builtin(node, name, args, Type.obj(ctx[:name]))
          end
          at = args.map { |a| type(a) }
          return new_object(node, ctx, at, true) if singleton && name == :new && !node.block
          cands = candidates(ctx, name, singleton)
          return invoke(node, cands, at) unless cands.empty?
          raise Unsupported.new("self.#{name} is not defined", node) if node.receiver
          return invoke(node, [@methods[name]], at) if @methods.key?(name) && !@methods[name][:perl]
          return nil
        end
        raise Unsupported.new("self outside a method of a class", node) if node.receiver
        nil
      end
    end
  end
end

module Ppism
  module RubyToPerl
    # A class is a Perl package and an object a blessed hash reference whose
    # keys are the instance variables. A method that takes a block gets it
    # as a code ref in its last argument (undef when no block is given).
    class Emitter
      # Operator methods need a Perl name.
      OPERATOR_METHODS = {
        :== => "equals", :+ => "plus", :- => "minus", :* => "times", :/ => "divided_by", :% => "modulo",
        :< => "less_than", :> => "greater_than", :<= => "at_most", :>= => "at_least", :<=> => "compare",
        :[] => "at", :-@ => "negate"
      }.freeze

      private

      def meth_name(name, node)
        return OPERATOR_METHODS[name] if OPERATOR_METHODS.key?(name)
        n = name.to_s
        fail!("a method named #{n}", node) unless n =~ /\A[a-z_]\w*[?!=]?\z/
        return "set_#{n.chomp("=")}" if n.end_with?("=")
        sub_name(name)
      end

      def class_stmt(node, depth)
        info = @types.classes[node.name]
        saved = @class
        @class = info
        lines = [ind(depth) + "package #{info[:name]} {"]
        pad = ind(depth + 1)
        helper(:rb_exception) if @types.exception_class?(info)
        subs = []
        subs << [pad + "use parent -norequire, \"#{info[:parent][:name]}\";"] if info[:parent]
        subs << new_sub(info, depth + 1) unless info[:parent]
        (node.body ? node.body.body : []).each do |s|
          if s.is_a?(Prism::DefNode)
            m = s.receiver ? info[:smethods][s.name] : info[:methods][s.name]
            subs << define(s, depth + 1, m)
          else
            subs.concat(attr_subs(s, depth + 1))
          end
        end
        subs.each_with_index do |sub, i|
          lines << "" if i > 0 && (sub.size > 1 || subs[i - 1].size > 1)
          lines.concat(sub)
        end
        lines << ind(depth) + "}"
      ensure
        @class = saved
      end

      # new for a class with no superclass; the classes below inherit it.
      def new_sub(info, depth)
        pad = ind(depth)
        inner = ind(depth + 1)
        family = [info, *@types.descendants(info)]
        if family.none? { |c| c[:methods].key?(:initialize) }
          return [pad + "sub new {", inner + "my ($class) = @_;", inner + "return bless {}, $class;", pad + "}"]
        end
        call = "$self->initialize(@args);"
        call = "$self->initialize(@args) if $self->can(\"initialize\");" unless info[:methods].key?(:initialize)
        [pad + "sub new {", inner + "my ($class, @args) = @_;", inner + "my $self = bless {}, $class;",
         inner + call, inner + "return $self;", pad + "}"]
      end

      def attr_subs(call, depth)
        pad = ind(depth)
        kinds = { attr_reader: [:reader], attr_writer: [:writer], attr_accessor: %i[reader writer] }
        args(call).flat_map do |a|
          key = a.unescaped
          kinds[call.name].map do |k|
            if k == :reader
              [pad + "sub #{meth_name(key.to_sym, a)} { my ($self) = @_; return $self->{#{key}}; }"]
            else
              [pad + "sub set_#{key} { my ($self, $value) = @_; return $self->{#{key}} = $value; }"]
            end
          end
        end
      end

      def self_exp(node)
        m = @method
        fail!("self outside a method of a class", node) unless @class && m && m[:owner]
        Exp.new(m[:kind] == :singleton ? "$class" : "$self", ATOM)
      end

      def ivar(node) = Exp.new("$self->{#{node.name.to_s.delete_prefix("@")}}", ATOM)

      # Expressions this file adds; nil for the rest.
      def class_expr(node)
        case node
        when Prism::InstanceVariableReadNode then ivar(node)
        when Prism::InstanceVariableWriteNode
          Exp.new("#{ivar(node).code} = #{paren(expr(node.value), ASSIGN)}", ASSIGN)
        when Prism::InstanceVariableOperatorWriteNode then Exp.new(op_assign(node, ivar(node).code), ASSIGN)
        when Prism::InstanceVariableOrWriteNode then or_assign(node, ivar(node).code)
        when Prism::SelfNode then self_exp(node)
        when Prism::ConstantReadNode
          helper(:rb_exception) if @types.classes[node.name] && @types.classes[node.name][:builtin]
          Exp.new(perl_str(node.name.to_s), ATOM)
        when Prism::CallOperatorWriteNode then call_op_assign(node)
        when Prism::YieldNode
          fail!("yield outside a def", node) unless @block_var
          Exp.new("#{@block_var}->(#{args(node).map { |a| paren(expr(a), ASSIGN) }.join(", ")})", ATOM)
        when Prism::SuperNode, Prism::ForwardingSuperNode then super_exp(node)
        when Prism::RescueModifierNode then rescue_modifier(node)
        when Prism::BeginNode then fail!("begin as a value here (assign it to a variable)", node)
        end
      end

      def super_exp(node)
        recv = self_exp(node)
        codes = if node.is_a?(Prism::ForwardingSuperNode)
                  p = @method[:node].parameters
                  p ? (p.requireds + p.optionals).map { |x| pvar(x.name) } : []
                else
                  args(node).map { |a| paren(expr(a), ASSIGN) }
                end
        name = meth_name(@method[:node].name, node)
        Exp.new("#{recv.code}->SUPER::#{name}#{codes.empty? ? "" : "(#{codes.join(", ")})"}", ATOM)
      end

      # Calls that involve classes, blocks or exceptions; nil for the rest.
      def class_call(node)
        recv = node.receiver
        name = node.name
        if recv.nil?
          return raise_exp(node) if name == :raise
          if name == :block_given?
            fail!("block_given? outside a def that takes a block", node) unless @block_var
            return Exp.new("defined(#{@block_var})", ATOM)
          end
          return self_call(node) if @class && @method && @method[:owner]
          return nil
        end
        return self_call(node) if recv.is_a?(Prism::SelfNode)
        return nil if recv.is_a?(Prism::ConstantPathNode)
        if recv.is_a?(Prism::ConstantReadNode)
          info = @types.classes[recv.name]
          return nil unless info
          helper(:rb_exception) if info[:builtin]
          return Exp.new("#{recv.name}->new#{arg_list(args(node).map { |a| paren(expr(a), ASSIGN) })}", ATOM) if name == :new
          return method_call(Exp.new(recv.name.to_s, ATOM), node, @types.candidates(info, name, true))
        end
        rt = type(recv)
        rt = Type.without_nil(rt) if Type.nullable?(rt) && !Types::NIL_AWARE.include?(name)
        if Type.proc?(rt) && name == :call
          return Exp.new("#{paren(expr(recv), ATOM)}->(#{args(node).map { |a| paren(expr(a), ASSIGN) }.join(", ")})", ATOM)
        end
        if rt == Type::CLS
          case name
          when :name, :to_s, :inspect then return expr(recv)
          when :==, :!= then return binary(name == :== ? "eq" : "ne", expr(recv), expr(args(node)[0]), EQ)
          end
        end
        return nil unless Type.obj?(rt)
        return nil if name == :nil?
        builtin = obj_builtin(expr(recv), node)
        return builtin if builtin
        case name
        when :!=
          eq = method_call(expr(recv), node, obj_cands(rt, :==), :==)
          Exp.new("!#{paren(eq, UNARY)}", UNARY)
        else
          method_call(expr(recv), node, obj_cands(rt, name))
        end
      end

      # obj.count += 1: obj is a variable or self, so it is read twice.
      def call_op_assign(node)
        recv = expr(node.receiver)
        cur = Exp.new("#{paren(recv, ATOM)}->#{meth_name(node.read_name, node)}", ATOM)
        lt = type(node)
        value = binop_exp(node, node.binary_operator, lt, cur, expr(node.value))
        Exp.new("#{paren(recv, ATOM)}->#{meth_name(node.write_name, node)}(#{value.code})", ATOM)
      end

      def binop_exp(node, op, lt, l, r)
        if Type.stringy?(lt)
          return binary(".", l, r, ADD) if op == :+
          return repeat(l, r) if op == :*
        end
        return Exp.new("#{helper(:rb_idiv)}(#{l.code}, #{paren(r, ASSIGN)})", ATOM) if lt == Type::INT && op == :/
        return Exp.new("int(#{binary("**", l, r, POW, right: true).code})", ATOM) if lt == Type::INT && op == :**
        fail!("#{op}= on #{Type.show(lt)}", node) unless Type.numeric?(lt) && NUM_OPS.key?(op) || (op == :/ && Type.numeric?(lt))
        op == :/ ? binary("/", l, r, MUL) : binary(op.to_s, l, r, NUM_OPS[op])
      end

      def obj_builtin(recv, node)
        case node.name
        when :class then Exp.new("ref(#{recv.code})", ATOM)
        when :is_a?, :kind_of? then Exp.new("#{paren(recv, ATOM)}->isa(#{perl_str(args(node)[0].name.to_s)})", ATOM)
        when :instance_of?
          binary("eq", Exp.new("ref(#{recv.code})", ATOM), Exp.new(perl_str(args(node)[0].name.to_s), ATOM), EQ)
        end
      end

      def obj_cands(rt, name) = Type.classes(rt).flat_map { |c| @types.candidates(@types.classes[c], name) }.uniq

      # A call with no receiver, or self, in a method of a class.
      def self_call(node)
        recv = self_exp(node)
        name = node.name
        singleton = @method[:kind] == :singleton
        if singleton && name == :new
          return Exp.new("$class->new#{arg_list(args(node).map { |a| paren(expr(a), ASSIGN) })}", ATOM)
        end
        if !singleton && %i[class is_a? kind_of? instance_of?].include?(name)
          return obj_builtin(recv, node)
        end
        cands = @types.candidates(@class, name, singleton)
        return method_call(recv, node, cands) unless cands.empty?
        nil
      end

      def arg_list(codes) = codes.empty? ? "" : "(#{codes.join(", ")})"

      # recv->name(args), with the block slot when the method has one.
      def method_call(recv, node, cands, name = node.name)
        codes = args(node).map { |a| paren(expr(a), ASSIGN) }
        takes = cands.map { |m| m[:block] ? true : false }.uniq
        fail!("#{name}: some of its methods take a block and some do not", node) if takes.size > 1
        codes << block_arg(node) if takes == [true]
        Exp.new("#{paren(recv, ATOM)}->#{meth_name(name, node)}#{arg_list(codes)}", ATOM)
      end

      # Ruby's to_s / inspect of an object: the method, which every class
      # it may be must have (Ruby's default shows an address).
      def obj_method(t, e, name, node)
        missing = Type.classes(t).reject { |c| @types.find_method(@types.classes[c], name) }
        fail!("#{name} of #{missing[0]}, which does not define #{name}", node) unless missing.empty?
        # puts / "#{}" take to_s only when it gives a String.
        rets = obj_cands(t, name).map { |m| m[:builtin] || m[:ret] }
        fail!("#{name} that does not return a String", node) unless rets.all? { |r| r == Type::STR }
        Exp.new("#{paren(e, ATOM)}->#{name}", ATOM)
      end

      # ---- blocks given to defs

      def user_args(node, m)
        codes = args(node).map { |a| paren(expr(a), ASSIGN) }
        codes << block_arg(node) if m && m[:block]
        codes.join(", ")
      end

      def block_arg(node)
        blk = node.block
        return "undef" unless blk
        return expr(blk.expression).code if blk.is_a?(Prism::BlockArgumentNode)
        block_sub(blk)
      end

      def block_var_for(defn)
        p = defn.parameters
        return pvar(p.block.name) if p && p.block
        defn.locals.include?(:block) ? "$yield_block" : "$block"
      end

      # sub { ... } for a block: its next returns from the sub; break and
      # return would have to leave the def that yields, which a sub cannot.
      def block_sub(block)
        depth = (@depth || 0) + 1
        names = block_param_names(block)
        jumps = {}.compare_by_identity
        direct_jumps(block.body, jumps)
        t = type(block.body)
        ret = !(t.empty? || t == Type::NIL)
        saved = [@sub_jumps, @sink]
        @sub_jumps = jumps
        @sink = nil
        lines = []
        lines << ind(depth) + "my (#{names.map { |n| pvar(n) }.join(", ")}) = @_;" unless names.empty?
        lines.concat(scope_body(block.body, block, names, depth, ret: ret))
        @sub_jumps, @sink = saved
        "sub {\n#{lines.join("\n")}\n#{ind(depth - 1)}}"
      end

      def direct_jumps(node, found)
        return if node.nil? || node.is_a?(Prism::DefNode)
        fail!("return in a block given to a def", node) if node.is_a?(Prism::ReturnNode)
        found[node] = true if node.is_a?(Prism::NextNode) || node.is_a?(Prism::BreakNode)
        loopish = node.is_a?(Prism::WhileNode) || node.is_a?(Prism::UntilNode) || node.is_a?(Prism::BlockNode)
        node.compact_child_nodes.each do |c|
          if loopish
            no_return(c)
          else
            direct_jumps(c, found)
          end
        end
      end

      def no_return(node)
        return if node.nil? || node.is_a?(Prism::DefNode)
        fail!("return in a block given to a def", node) if node.is_a?(Prism::ReturnNode)
        node.compact_child_nodes.each { |c| no_return(c) }
      end

      def block_next(node)
        value = node.arguments && node.arguments.arguments[0]
        value ? "return #{expr(value).code};" : "return;"
      end

      # list.each(&block) as a def's value: the list. A list that a method
      # like select has just made is new, so a copy of it is as good.
      def each_proc_ret(node, depth)
        recv = node.receiver
        if plain?(recv)
          return [proc_each_stmt(node, depth), ind(depth) + ret_line(expr(recv).code)]
        end
        fresh_list = recv.is_a?(Prism::CallNode) && LIST_METHODS.include?(recv.name)
        fail!("each(&block) as the value of a def", node) unless fresh_list
        blk = expr(node.block.expression).code
        [ind(depth) + ret_line("[map { #{blk}->($_); $_ } #{list_of(recv)}]")]
      end

      # list.each(&block)
      def proc_each_stmt(node, depth)
        "#{ind(depth)}#{expr(node.block.expression).code}->($_) for #{list_of(node.receiver).delete_prefix("(").delete_suffix(")")};"
      end
    end
  end
end

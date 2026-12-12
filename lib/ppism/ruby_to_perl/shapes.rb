module Ppism
  module RubyToPerl
    # Questions about the shape of the Ruby tree that both Types (which works
    # out the types) and Emitter (which writes the Perl) ask on their way down
    # the same tree.
    module Shapes
      def breaks?(node)
        return false if node.nil?
        return true if node.is_a?(Prism::BreakNode)
        node.compact_child_nodes.any? { |c| breaks?(c) }
      end

      def runtime?(recv) = recv.is_a?(Prism::ConstantPathNode) && recv.slice == "Ppism::Runtime"

      SELF_BUILTINS = %i[class is_a? kind_of? instance_of?].freeze
      OBJ_BUILTINS = (SELF_BUILTINS + %i[nil? !=]).freeze
      CLASS_BUILTINS = %i[name to_s inspect == !=].freeze

      def call_kind(types, node, cls, meth)
        recv = node.receiver
        name = node.name
        in_method = cls && meth && meth[:owner]
        if recv.nil?
          return [:raise] if name == :raise
          return [:block_given] if name == :block_given?
          return in_method ? self_kind(types, node, cls, meth) : nil
        end
        return (in_method ? self_kind(types, node, cls, meth) : [:self_outside]) if recv.is_a?(Prism::SelfNode)
        return nil if recv.is_a?(Prism::ConstantPathNode)
        if recv.is_a?(Prism::ConstantReadNode)
          info = types.classes[recv.name]
          return nil unless info
          return [name == :new ? :class_new : :class_method, info, types.candidates(info, name, true)]
        end
        rt = yield
        rt = Type.without_nil(rt) if Type.nullable?(rt) && !Types::NIL_AWARE.include?(name)
        return [:proc_call, rt] if Type.proc?(rt) && name == :call
        return [CLASS_BUILTINS.include?(name) ? :cls_builtin : :cls_other] if rt == Type::CLS
        return nil unless Type.obj?(rt)
        OBJ_BUILTINS.include?(name) ? [:obj_builtin, rt] : [:obj_call, rt]
      end

      def self_kind(types, node, cls, meth)
        name = node.name
        singleton = meth[:kind] == :singleton
        return [:self_builtin] if !singleton && SELF_BUILTINS.include?(name)
        cands = types.candidates(cls, name, singleton)
        return [:self_new, cands] if singleton && name == :new
        cands.empty? ? [:self_missing] : [:self_method, cands]
      end
    end
  end
end

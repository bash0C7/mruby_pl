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
    end
  end
end

module Ppism
  module RubyToPerl
    # The round trip: the Ruby that ppism writes from Perl calls
    # Ppism::Runtime wherever Ruby and Perl differ. Each call already means
    # the Perl operation, so it goes back to that operation, and its
    # values stay Perl values (type pl) with no Ruby conversion.
    class Emitter
      RT_BINARY = {
        add: ["+", ADD], sub: ["-", ADD], mul: ["*", MUL], div: ["/", MUL], mod: ["%", MUL],
        concat: [".", ADD], num_eq: ["==", EQ], num_ne: ["!=", EQ], num_lt: ["<", REL], num_gt: [">", REL],
        num_le: ["<=", REL], num_ge: [">=", REL], num_cmp: ["<=>", EQ], str_eq: ["eq", EQ], str_ne: ["ne", EQ],
        str_lt: ["lt", REL], str_gt: ["gt", REL], str_le: ["le", REL], str_ge: ["ge", REL], str_cmp: ["cmp", EQ]
      }.freeze

      private

      def runtime?(recv) = recv.is_a?(Prism::ConstantPathNode) && recv.slice == "Ppism::Runtime"

      def perl_sub?(name) = @types.methods[name] && @types.methods[name][:perl]

      # One argument of a Runtime call as Perl: *a spreads the array.
      def rt_arg(a)
        a.is_a?(Prism::SplatNode) ? list_of(a.expression) : paren(expr(a), ASSIGN)
      end

      # Items of a Perl list: an array value spreads, as Perl lists flatten.
      def rt_items(as)
        as.map do |a|
          next list_of(a.expression) if a.is_a?(Prism::SplatNode)
          Type.array?(type(a)) ? list_of(a) : paren(expr(a), ASSIGN)
        end.join(", ")
      end

      def runtime_call(node)
        as = args(node)
        name = node.name
        if RT_BINARY.key?(name)
          op, prec = RT_BINARY[name]
          return binary(op, expr(as[0]), expr(as[1]), prec)
        end
        case name
        when :pow then binary("**", expr(as[0]), expr(as[1]), POW, right: true)
        when :repeat then repeat(expr(as[0]), expr(as[1]))
        when :str, :bool_val then expr(as[0])
        when :truthy? then expr(as[0])
        when :length then Exp.new("length(#{expr(as[0]).code})", ATOM)
        when :interp_array then Exp.new("join(\" \", #{list_of(as[0])})", ATOM)
        when :join then Exp.new("join(#{rt_arg(as[0])}, #{rt_items(as.drop(1))})", ATOM)
        when :sort then Exp.new("[sort #{list_of(as[0])}]", ATOM)
        when :list_of, :flatten_list, :list_ret then Exp.new("[#{rt_items(as)}]", ATOM)
        when :scalar_of then Exp.new("scalar(#{expr(as[0]).code})", ATOM)
        when :hget then subscript(expr(as[0]), "{", expr(as[1]).code, "}")
        when :hash_from then Exp.new("{#{rt_items(as)}}", ATOM)
        when :set_elem
          Exp.new("#{subscript(expr(as[0]), "[", expr(as[1]).code, "]").code} = #{paren(expr(as[2]), ASSIGN)}", ASSIGN)
        when :push, :unshift then Exp.new("#{name}(#{deref(expr(as[0]))}, #{rt_items(as.drop(1))})", ATOM)
        else
          fail!("Ppism::Runtime.#{name}", node)
        end
      end

      # The list form of list_of / flatten_list / sort / list_ret.
      def runtime_list(node)
        as = args(node)
        case node.name
        when :list_of, :flatten_list, :list_ret then "(#{rt_items(as)})"
        when :sort then "sort #{list_of(as[0])}"
        end
      end

      def runtime_stmt(node, depth)
        pad = ind(depth)
        case node.name
        when :print then [pad + "print#{spaced(rt_items(args(node)))};"]
        when :printf then [pad + "printf(#{rt_items(args(node))});"]
        when :push, :unshift then [pad + bare_call(runtime_call(node).code) + ";"]
        when :each_topic
          block = node.block
          [pad + "for (#{list_of(args(node)[0]).delete_prefix("(").delete_suffix(")")}) {",
           *scope_body(block.body, block, [], depth + 1), pad + "}"]
        end
      end

      # return in a def that ppism wrote: an array goes back as a list,
      # which is what the Perl sub returned (and Perl's caller decides,
      # by context, whether it wants the list or the count).
      def perl_return(value)
        return "return;" if value.nil?
        if value.is_a?(Prism::CallNode) && runtime?(value.receiver) && value.name == :list_ret
          return args(value).empty? ? "return;" : "return #{runtime_list(value)};"
        end
        return "return #{list_of(value)};" if Type.array?(type(value))
        "return #{expr(value).code};"
      end
    end
  end
end

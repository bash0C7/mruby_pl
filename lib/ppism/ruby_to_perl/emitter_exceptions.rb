module Ppism
  module RubyToPerl
    # raise is die with an exception object (Prelude rb_exception), and
    # begin / rescue is eval { ...; 1 }: the part that eval runs cannot
    # return, next or break, as those would only leave the eval.
    class Emitter
      private

      def raise_exp(node)
        helper(:rb_exception)
        as = args(node)
        if as.empty?
          fail!("raise with nothing to re-raise", node) unless @rescue_errs && !@rescue_errs.empty?
          return Exp.new("die #{@rescue_errs.last}", LOW)
        end
        first = as[0]
        if first.is_a?(Prism::ConstantReadNode)
          rest = as.drop(1).map { |a| paren(expr(a), ASSIGN) }
          return Exp.new("die #{first.name}->new#{arg_list(rest)}", LOW)
        end
        return Exp.new("die RuntimeError->new(#{expr(first).code})", LOW) if type(first) == Type::STR
        Exp.new("die #{paren(expr(first), LOW + 1)}", LOW)
      end

      # A Perl name for a temporary that no Ruby variable has.
      def fresh(base)
        @program_locals ||= all_locals(@program, [])
        @fresh_used ||= []
        name = base
        n = 1
        while @program_locals.include?(name.to_sym) || @fresh_used.include?(name)
          n += 1
          name = "#{base}#{n}"
        end
        @fresh_used << name
        "$#{name}"
      end

      def all_locals(node, found)
        found.concat(node.locals) if node.respond_to?(:locals)
        node.compact_child_nodes.each { |c| all_locals(c, found) }
        found
      end

      # The rescue's error variable: each one is in its own block, so the
      # same name serves every rescue.
      def err_var
        @err_var ||= begin
          locals = all_locals(@program, [])
          %w[err error exception].find { |n| !locals.include?(n.to_sym) } || fresh("err")[1..]
        end
        "$#{@err_var}"
      end

      def no_jumps(node, what)
        return if node.nil?
        scan = lambda do |n, in_loop|
          return if n.nil? || n.is_a?(Prism::DefNode)
          fail!("return inside #{what}", n) if n.is_a?(Prism::ReturnNode)
          fail!("#{n.is_a?(Prism::NextNode) ? "next" : "break"} inside #{what}", n) if !in_loop && (n.is_a?(Prism::NextNode) || n.is_a?(Prism::BreakNode))
          loopish = in_loop || n.is_a?(Prism::WhileNode) || n.is_a?(Prism::UntilNode) || n.is_a?(Prism::BlockNode)
          n.compact_child_nodes.each { |c| scan.call(c, loopish) }
        end
        scan.call(node, false)
      end

      def rescue_clauses(node)
        clauses = []
        r = node.rescue_clause
        while r
          clauses << r
          r = r.subsequent
        end
        clauses
      end

      # x = begin ... end: the begin keeps its value in x.
      def sunk_begin(node, depth, my)
        lines = []
        lines << ind(depth) + "my #{pvar(node.name)};" unless my.empty?
        saved = @sink
        @sink = pvar(node.name)
        lines.concat(begin_stmt(node.value, depth, ret: true))
        @sink = saved
        lines
      end

      def begin_stmt(node, depth, ret: false)
        fail!("else without rescue", node.else_clause) if node.else_clause && !node.rescue_clause
        return begin_ensure(node, depth, ret) if node.ensure_clause
        begin_rescue(node, depth, ret)
      end

      # ensure: everything else runs in an eval, so the ensure part runs
      # whether or not it died, and the error goes on afterwards.
      def begin_ensure(node, depth, ret)
        pad = ind(depth)
        no_jumps(node.statements, "begin ... ensure")
        rescue_clauses(node).each { |r| no_jumps(r.statements, "begin ... ensure") }
        no_jumps(node.else_clause, "begin ... ensure")
        no_jumps(node.ensure_clause, "ensure")
        lines = []
        saved = @sink
        result = nil
        if ret
          result = fresh("result")
          lines << pad + "my #{result};"
          @sink = result
        end
        inner = begin_rescue(node, depth + 1, ret)
        @sink = saved
        ok = fresh("ok")
        err = fresh("error")
        lines << pad + "my #{ok} = eval {"
        lines.concat(inner)
        lines << ind(depth + 1) + "1;"
        lines << pad + "};"
        lines << pad + "my #{err} = $@;"
        lines.concat(body_lines(node.ensure_clause.statements, depth))
        lines << pad + "die #{err} unless #{ok};"
        lines << pad + ret_line(result) if ret
        lines
      end

      def begin_rescue(node, depth, ret)
        clauses = rescue_clauses(node)
        return body_lines(node.statements, depth, ret: ret) if clauses.empty?
        pad = ind(depth)
        inner = ind(depth + 1)
        no_jumps(node.statements, "begin ... rescue")
        retrying = clauses.any? { |r| has_retry?(r.statements) }
        if retrying
          clauses.each { |r| no_jumps(r.statements, "a rescue that retries") }
          @retry_count = (@retry_count || 0) + 1
          label = "RETRY#{@retry_count == 1 ? "" : @retry_count}"
        end
        lines = []
        result = nil
        # eval's block cannot return from the sub, so a returned value
        # waits in a variable until the eval is over.
        if ret && @sink.nil? && !node.else_clause
          result = fresh("result")
          lines << pad + "my #{result};"
        end
        saved = @sink
        @sink = result if result
        body = body_lines(node.statements, depth + 1, ret: ret && !node.else_clause)
        @sink = saved
        after = if node.else_clause then body_lines(node.else_clause.statements, depth + 1, ret: ret)
                elsif result then [inner + "return #{result};"]
                else []
                end
        lines << pad + "#{label}: {" if retrying
        d = retrying ? depth + 1 : depth
        body = body.map { |l| (retrying ? INDENT : "") + l }
        after = after.map { |l| (retrying ? INDENT : "") + l }
        lines << ind(d) + "#{after.empty? ? "unless" : "if"} (eval {"
        lines.concat(body)
        lines << ind(d + 1) + "1;"
        lines << ind(d) + "}) {"
        unless after.empty?
          lines.concat(after)
          lines << ind(d) + "} else {"
        end
        lines.concat(rescue_chain(clauses, d + 1, ret, label))
        lines << ind(d) + "}"
        lines << pad + "}" if retrying
        lines
      end

      def has_retry?(node)
        return false if node.nil? || node.is_a?(Prism::DefNode) || node.is_a?(Prism::BeginNode)
        return true if node.is_a?(Prism::RetryNode)
        node.compact_child_nodes.any? { |c| has_retry?(c) }
      end

      def retry_label(node)
        fail!("retry outside a rescue", node) unless @retry_labels && @retry_labels.last
        @retry_labels.last
      end

      # The rescue clauses in order; with no clause for StandardError the
      # error goes on up.
      def rescue_chain(clauses, depth, ret, label)
        pad = ind(depth)
        err = err_var
        lines = [pad + "my #{err} = #{helper(:rb_error)}($@);"]
        (@rescue_errs ||= []).push(err)
        (@retry_labels ||= []).push(label)
        catch_all = ->(r) { r.exceptions.empty? || r.exceptions.any? { |e| e.name == :StandardError } }
        if catch_all.call(clauses[0])
          lines.concat(rescue_body(clauses[0], depth, ret, err))
          return lines
        end
        clauses.each_with_index do |r, i|
          if catch_all.call(r)
            lines << pad + "} else {"
            lines.concat(rescue_body(r, depth + 1, ret, err))
            lines << pad + "}"
            return lines
          end
          test = r.exceptions.map { |e| "#{err}->isa(#{perl_str(e.name.to_s)})" }.join(" || ")
          lines << pad + "#{i.zero? ? "if" : "} elsif"} (#{test}) {"
          lines.concat(rescue_body(r, depth + 1, ret, err))
        end
        lines << pad + "} else {"
        lines << ind(depth + 1) + "die #{err};"
        lines << pad + "}"
      ensure
        @rescue_errs.pop
        @retry_labels.pop
      end

      def rescue_body(r, depth, ret, err)
        lines = []
        lines << ind(depth) + "#{pvar(r.reference.name)} = #{err};" if r.reference
        lines.concat(body_lines(r.statements, depth, ret: ret))
      end

      def rescue_modifier_stmt(node, depth)
        no_jumps(node.expression, "x rescue y")
        helper(:rb_exception)
        pad = ind(depth)
        body = stmt(node.expression, 0).join(" ").chomp(";")
        return [pad + "eval { #{body}; 1 };"] if node.rescue_expression.is_a?(Prism::NilNode)
        [pad + "unless (eval { #{body}; 1 }) {",
         *body_lines(Struct.new(:body).new([node.rescue_expression]), depth + 1), pad + "}"]
      end

      # x rescue y: eval's value is x, or y when it died.
      def rescue_modifier(node)
        no_jumps(node.expression, "x rescue y")
        helper(:rb_exception)
        v = fresh("value")
        Exp.new("do { my #{v}; eval { #{v} = #{paren(expr(node.expression), ASSIGN)}; 1 } ? #{v} : #{paren(expr(node.rescue_expression), COND)} }", ATOM)
      end
    end
  end
end

module Ppism
  module RubyToPerl
    # Walks prism's tree with the inferred types and writes Perl. Expressions
    # come back as Exp (code + precedence) so parentheses appear only where
    # Perl needs them.
    class Emitter
      Exp = Struct.new(:code, :prec)

      ATOM = 100
      POW = 90
      UNARY = 80
      MUL = 70
      ADD = 60
      REL = 45
      EQ = 40
      AND = 25
      OR = 20
      RANGE = 15
      COND = 10
      ASSIGN = 5
      LOW = 1

      INDENT = "    "

      # Perl builtins a Ruby method name would otherwise call instead of the sub.
      PERL_BUILTINS = %w[
        abs atan2 chomp chop chr close cos defined delete die do each eof eval exec exists exit exp
        format glob grep hex index int join keys last lc lcfirst length local log lstat map mkdir
        next oct open ord pack pop pos print printf push quotemeta rand read redo ref rename require
        return reverse rindex rmdir say scalar shift sin sleep sort splice split sprintf sqrt srand
        stat sub substr system tie time uc ucfirst undef unlink unpack unshift untie values wait
        wantarray warn write
      ].freeze

      def initialize(program, types, src)
        @program = program
        @types = types
        @src = src
        @helpers = []
      end

      def emit
        lines = scope_body(@program.statements, @program, [], 0)
        out = +"use strict;\nuse warnings;\n"
        out << "use utf8;\nbinmode(STDOUT, \":encoding(UTF-8)\");\n" unless @src.ascii_only?
        out << "use List::Util ();\n" if @list_util
        out << "use POSIX ();\n" if @posix
        globals = collect_globals(@program)
        out << "our (#{globals.join(", ")});\n" unless globals.empty?
        out << "\n" << lines.join("\n") << "\n"
        out << "\n" << Prelude.render(@helpers) unless @helpers.empty?
        out
      end

      private

      def type(node) = @types[node]

      # Ruby globals other than ppism's topic, declared with our.
      def collect_globals(node, found = [])
        if node.is_a?(Prism::GlobalVariableWriteNode) || node.is_a?(Prism::GlobalVariableReadNode) ||
           node.is_a?(Prism::GlobalVariableOperatorWriteNode)
          found << gvar(node.name) unless node.name == :$ppism_topic || found.include?(gvar(node.name))
        end
        node.compact_child_nodes.each { |c| collect_globals(c, found) }
        found
      end

      def gvar(name) = name == :$ppism_topic ? "$_" : name.to_s

      # Inside a class's package the helpers are main's.
      def helper(name)
        @helpers << name
        @class ? "main::#{name}" : name.to_s
      end

      def fail!(message, node) = raise(Unsupported.new(message, node))

      # ---- names

      def pvar(name)
        return @alias[name] if @alias && @alias.key?(name)
        n = name.to_s
        n = "_unused" if n == "_"
        "$#{n}"
      end

      def sub_name(name)
        n = name.to_s.sub(/\?\z/, "_p").sub(/!\z/, "_bang")
        n = "#{n}_" if PERL_BUILTINS.include?(n)
        n
      end

      # ---- scopes and declarations

      # The statements of a program, def or block body, with each local
      # declared by `my`: at its first assignment when that is a statement
      # of this body, otherwise all together at the top.
      def scope_body(stmts_node, scope, params, depth, ret: false)
        stmts = stmts_node ? stmts_node.body : []
        locals = scope.locals - params
        first = {}
        locals.each do |name|
          i = stmts.index { |s| mentions?(s, name) }
          first[name] = i if i
        end
        inline = Hash.new { |h, k| h[k] = [] }
        hoisted = []
        first.each do |name, i|
          if declares_here?(stmts[i], name, first, i)
            inline[i] << name
          else
            hoisted << name
          end
        end
        lines = []
        unless hoisted.empty?
          vars = hoisted.map { |n| pvar(n) }
          lines << ind(depth) + (vars.size == 1 ? "my #{vars[0]};" : "my (#{vars.join(", ")});")
        end
        stmts.each_with_index do |s, i|
          sub = s.is_a?(Prism::DefNode) || s.is_a?(Prism::ClassNode)
          lines << "" if sub && !lines.empty? && lines.last != ""
          last = ret && i == stmts.size - 1
          lines.concat(last ? ret_stmt(s, depth, inline[i]) : stmt(s, depth, inline[i]))
          lines << "" if sub && i < stmts.size - 1
        end
        lines
      end

      def declares_here?(s, name, first, i)
        case s
        when Prism::LocalVariableWriteNode
          s.name == name && !mentions?(s.value, name)
        when Prism::MultiWriteNode
          names = s.lefts.map { |t| t.is_a?(Prism::LocalVariableTargetNode) ? t.name : nil }
          names << s.rest.expression.name if s.rest
          names.all? { |n| n && first[n] == i } && names.none? { |n| mentions?(s.value, n) }
        else
          false
        end
      end

      VAR_NODES = [
        Prism::LocalVariableReadNode, Prism::LocalVariableWriteNode, Prism::LocalVariableTargetNode,
        Prism::LocalVariableOperatorWriteNode, Prism::LocalVariableOrWriteNode, Prism::LocalVariableAndWriteNode
      ].freeze

      def mentions?(node, name)
        return false if node.nil? || node.is_a?(Prism::DefNode)
        return false if node.is_a?(Prism::BlockNode) && node.locals.include?(name)
        return true if VAR_NODES.any? { |k| node.is_a?(k) } && node.name == name
        node.compact_child_nodes.any? { |c| mentions?(c, name) }
      end

      def ind(depth) = INDENT * depth

      # ---- statements

      def stmt(node, depth, declare = [])
        saved = @depth
        @depth = depth
        stmt_at(node, depth, declare)
      ensure
        @depth = saved
      end

      def stmt_at(node, depth, declare)
        pad = ind(depth)
        case node
        when Prism::DefNode then define(node, depth)
        when Prism::ClassNode then class_stmt(node, depth)
        when Prism::BeginNode then begin_stmt(node, depth)
        when Prism::RetryNode then [pad + "redo #{retry_label(node)};"]
        when Prism::RescueModifierNode then rescue_modifier_stmt(node, depth)
        when Prism::IfNode, Prism::UnlessNode then if_stmt(node, depth)
        when Prism::WhileNode, Prism::UntilNode then while_stmt(node, depth)
        when Prism::ReturnNode
          value = node.arguments && node.arguments.arguments[0]
          return [pad + perl_return(value)] if @perl_sub
          [pad + (value ? "return #{expr(value).code};" : "return;")]
        when Prism::BreakNode
          fail!("break in a block given to a def", node) if @sub_jumps && @sub_jumps[node]
          [pad + "last;"]
        when Prism::NextNode
          return [pad + block_next(node)] if @sub_jumps && @sub_jumps[node]
          [pad + "next;"]
        when Prism::LocalVariableWriteNode
          my = declare.include?(node.name) ? "my " : ""
          return sunk_begin(node, depth, my) if node.value.is_a?(Prism::BeginNode)
          [pad + "#{my}#{pvar(node.name)} = #{expr(node.value).code};"]
        when Prism::MultiWriteNode
          return multi_rest(node, depth, declare) if node.rest
          vars = node.lefts.map { |t| pvar(t.name) }.join(", ")
          my = declare.empty? ? "" : "my "
          [pad + "#{my}(#{vars}) = #{list(node.value)};"]
        when Prism::GlobalVariableWriteNode, Prism::GlobalVariableOperatorWriteNode
          [pad + expr(node).code + ";"]
        when Prism::LocalVariableOperatorWriteNode then [pad + op_assign(node) + ";"]
        when Prism::LocalVariableOrWriteNode then [pad + or_assign(node).code + ";"]
        when Prism::CaseNode then case_stmt(node, depth)
        when Prism::CallNode
          return [proc_each_stmt(node, depth)] if node.block.is_a?(Prism::BlockArgumentNode) && node.name == :each && node.receiver
          (runtime?(node.receiver) && runtime_stmt(node, depth)) ||
            call_stmt(node, depth) || block_stmt(node, depth) || [pad + bare_call(expr(node).code) + ";"]
        when Prism::IndexOperatorWriteNode, Prism::IndexOrWriteNode
          [pad + expr(node).code + ";"]
        when Prism::StatementsNode
          node.body.flat_map { |s| stmt(s, depth) }
        else
          [pad + expr(node).code + ";"]
        end
      end

      # push(@$a, 1) reads better as a statement without the parentheses.
      def bare_call(code)
        code.sub(/\A(push|unshift)\((.*)\)\z/m, '\1 \2')
      end

      def body_lines(stmts_node, depth, ret: false)
        return (ret ? [ind(depth) + ret_line("undef")] : []) unless stmts_node
        body = stmts_node.body
        body.each_with_index.flat_map do |s, i|
          ret && i == body.size - 1 ? ret_stmt(s, depth) : stmt(s, depth)
        end
      end

      def if_stmt(node, depth, ret: false)
        pad = ind(depth)
        keyword = node.is_a?(Prism::IfNode) ? "if" : "unless"
        if modifier?(node) && !ret
          inner = stmt(node.statements.body[0], 0)
          if inner.size == 1 && node.statements.body.size == 1
            return [pad + inner[0].chomp(";") + " #{keyword} #{cond(node.predicate).code};"]
          end
        end
        lines = [pad + "#{keyword} (#{cond(node.predicate).code}) {"]
        lines.concat(body_lines(node.statements, depth + 1, ret: ret))
        rest = node.is_a?(Prism::IfNode) ? node.subsequent : node.else_clause
        has_else = false
        while rest
          if rest.is_a?(Prism::IfNode)
            lines << pad + "} elsif (#{cond(rest.predicate).code}) {"
            lines.concat(body_lines(rest.statements, depth + 1, ret: ret))
            rest = rest.subsequent
          else
            lines << pad + "} else {"
            lines.concat(body_lines(rest.statements, depth + 1, ret: ret))
            has_else = true
            rest = nil
          end
        end
        lines << pad + "}"
        lines << pad + ret_line("undef") if ret && !has_else
        lines
      end

      def modifier?(node)
        node.respond_to?(:end_keyword_loc) && node.end_keyword_loc.nil? &&
          !(node.is_a?(Prism::IfNode) && node.if_keyword_loc.nil?)
      end

      # Not one name: prism 1.x (CRuby's gem) calls the `end` of a while /
      # until closing_loc, prism 2.x (mruby-compiler's) end_keyword_loc.
      def loop_end_loc(node)
        node.respond_to?(:end_keyword_loc) ? node.end_keyword_loc : node.closing_loc
      end

      def while_stmt(node, depth)
        pad = ind(depth)
        keyword = node.is_a?(Prism::WhileNode) ? "while" : "until"
        fail!("begin ... end #{keyword}", node) if node.begin_modifier?
        if loop_end_loc(node).nil? && node.statements&.body&.size == 1
          inner = stmt(node.statements.body[0], 0)
          return [pad + inner[0].chomp(";") + " #{keyword} #{cond(node.predicate).code};"] if inner.size == 1
        end
        [pad + "#{keyword} (#{cond(node.predicate).code}) {", *body_lines(node.statements, depth + 1), pad + "}"]
      end

      # ---- output

      def call_stmt(node, depth)
        return nil if node.receiver
        case node.name
        when :puts then [ind(depth) + puts_stmt(node)]
        when :print then [ind(depth) + print_stmt(node)]
        when :p then args(node).empty? ? [] : [ind(depth) + p_stmt(node)]
        when :printf then [ind(depth) + format_call(node, "printf").code + ";"]
        when :loop
          fail!("loop without a block", node) unless node.block.is_a?(Prism::BlockNode)
          [ind(depth) + "while (1) {", *scope_body(node.block.body, node.block, [], depth + 1), ind(depth) + "}"]
        end
      end

      def or_assign(node, var = pvar(node.name))
        t = type(node)
        op = t.include?(:bool) || t == Type::PL ? "||=" : "//="
        Exp.new("#{var} #{op} #{paren(expr(node.value), ASSIGN)}", ASSIGN)
      end

      # ---- case / when

      def case_stmt(node, depth, ret: false)
        pad = ind(depth)
        lines = []
        subject = case_subject(node, depth, lines)
        node.conditions.each_with_index do |w, i|
          lines << pad + "#{i.zero? ? "if" : "} elsif"} (#{when_cond(subject, w).code}) {"
          lines.concat(body_lines(w.statements, depth + 1, ret: ret))
        end
        if node.else_clause
          lines << pad + "} else {"
          lines.concat(body_lines(node.else_clause.statements, depth + 1, ret: ret))
        end
        lines << pad + "}"
        lines << pad + ret_line("undef") if ret && !node.else_clause
        lines
      end

      # The value under test, evaluated once: a variable or literal as is,
      # anything else through a temporary declared just before the if.
      def case_subject(node, depth, lines)
        subj = node.predicate
        return nil unless subj
        return [expr(subj), type(subj)] if plain?(subj) || literal?(subj)
        fail!("case on a computed value as a value", node) unless lines
        @case_count = (@case_count || 0) + 1
        var = "$case_#{@case_count}"
        lines << ind(depth) + "my #{var} = #{expr(subj).code};"
        [Exp.new(var, ATOM), type(subj)]
      end

      def when_cond(subject, w)
        parts = w.conditions.map do |c|
          next cond(c) unless subject
          s, st = subject
          ct = type(c)
          if c.is_a?(Prism::RangeNode)
            fail!("a range of #{Type.show(st)}", c) unless Type.numeric?(st)
            hi = c.exclude_end? ? "<" : "<="
            next binary("&&", binary(">=", s, expr(c.left), REL), binary(hi, s, expr(c.right), REL), AND)
          end
          if Type.numeric?(st) && Type.numeric?(ct)
            binary("==", s, expr(c), EQ)
          elsif Type.stringy?(st) && Type.stringy?(ct)
            binary("eq", s, expr(c), EQ)
          else
            fail!("when #{Type.show(ct)} against #{Type.show(st)}", c)
          end
        end
        parts.reduce { |a, b| binary("||", a, b, OR) }
      end

      # if / case as a value: nested ?: when every branch is one expression.
      def branch_value(stmts, node)
        return Exp.new("undef", ATOM) if stmts.nil?
        body = stmts.is_a?(Prism::ElseNode) ? stmts.statements&.body : stmts.body
        fail!("a branch with several statements, used as a value", node) unless body && body.size == 1
        expr(body[0])
      end

      def ternary(c, a, b)
        Exp.new("#{paren(c, COND + 1)} ? #{paren(a, COND + 1)} : #{paren(b, COND)}", COND)
      end

      def if_value(node)
        rest = node.is_a?(Prism::IfNode) ? node.subsequent : node.else_clause
        c = cond(node.predicate)
        c = Exp.new("!#{paren(c, UNARY)}", UNARY) if node.is_a?(Prism::UnlessNode)
        other = if rest.is_a?(Prism::IfNode) then if_value(rest)
                else branch_value(rest, node)
                end
        ternary(c, branch_value(node.statements, node), other)
      end

      def case_value(node)
        subject = case_subject(node, 0, nil)
        result = branch_value(node.else_clause, node)
        node.conditions.reverse_each do |w|
          result = ternary(when_cond(subject, w), branch_value(w.statements, node), result)
        end
        result
      end

      def args(node) = node.arguments ? node.arguments.arguments : []

      # Each piece is [:text, raw] or [:exp, Exp], so neighbouring text
      # merges into one string literal.
      def puts_stmt(node)
        pieces = []
        as = args(node)
        pieces << [:text, "\n"] if as.empty?
        as.each { |a| pieces.concat(puts_pieces(a)) }
        "print" + spaced(render_pieces(pieces)) + ";"
      end

      def puts_pieces(a)
        t = type(a)
        if a.is_a?(Prism::StringNode)
          s = a.unescaped
          return [[:text, s.end_with?("\n") ? s : s + "\n"]]
        end
        if a.is_a?(Prism::InterpolatedStringNode)
          last = a.parts.last
          if last.is_a?(Prism::StringNode) || (last && !line_ending_possible?(last))
            ends = last.is_a?(Prism::StringNode) && last.unescaped.end_with?("\n")
            return [[:exp, interp_string(a, ends ? "" : "\n")]]
          end
          return [[:exp, Exp.new(helper(:rb_line) + "(" + expr(a).code + ")", ATOM)]]
        end
        if (t == Type::STR || t == Type::PL || Type.obj?(t)) && !joined_numbers?(a)
          return [[:exp, Exp.new(helper(:rb_line) + "(" + to_s(a).code + ")", ATOM)]] if Type.obj?(t)
          return [[:exp, Exp.new(helper(:rb_line) + "(" + expr(a).code + ")", ATOM)]]
        end
        return [[:exp, puts_array(a)]] if Type.array?(t)
        [[:exp, to_s(a)], [:text, "\n"]]
      end

      # numbers.join(sep) cannot end with a newline unless sep does.
      def joined_numbers?(a)
        return false unless a.is_a?(Prism::CallNode) && a.name == :join && a.receiver
        rt = type(a.receiver)
        elem = rt == Type::RANGE ? Type::INT : Type.elem(rt)
        sep = args(a)[0]
        Type.numeric?(elem) && (sep.nil? || (sep.is_a?(Prism::StringNode) && !sep.unescaped.end_with?("\n")))
      end

      # Whether an embedded #{} could end the string with a newline.
      def line_ending_possible?(part)
        return true unless part.is_a?(Prism::EmbeddedStatementsNode)
        t = type(part.statements)
        !(Type.numeric?(t) || t == Type::BOOL || t == Type::SYM || t == Type::NIL || Type.array?(t) || Type.hash?(t))
      end

      def print_stmt(node)
        fail!("print without arguments", node) if args(node).empty?
        pieces = args(node).flat_map do |a|
          case a
          when Prism::StringNode then [[:text, a.unescaped]]
          when Prism::InterpolatedStringNode then [[:exp, interp_string(a)]]
          else [[:exp, to_s(a)]]
          end
        end
        "print" + spaced(render_pieces(pieces)) + ";"
      end

      def spaced(list) = list.start_with?("(") ? list : " " + list

      def render_pieces(pieces)
        merged = []
        pieces.each do |kind, v|
          if kind == :text && merged.last && merged.last[0] == :text
            merged.last[1] += v
          else
            merged << [kind, kind == :text ? v.dup : v]
          end
        end
        out = merged.each_with_index.map do |(kind, v), i|
          next perl_str(v) if kind == :text
          # map / grep would take the rest of the list as their input.
          v.prec < ASSIGN && i < merged.size - 1 ? "(#{v.code})" : v.code
        end.join(", ")
        # `print (1 + 2) * 3` would print 3 and multiply the result.
        out.start_with?("(") ? "(#{out})" : out
      end

      # ---- strings

      def perl_str(s)
        out = +'"'
        s.each_char do |c|
          out << case c
                 when "\\" then "\\\\"
                 when '"' then '\\"'
                 when "$" then "\\$"
                 when "@" then "\\@"
                 when "\n" then "\\n"
                 when "\t" then "\\t"
                 when "\r" then "\\r"
                 when "\e" then "\\e"
                 else
                   c.ord < 0x20 || c.ord == 0x7f ? format("\\x{%02x}", c.ord) : c
                 end
        end
        out << '"'
      end

      def interp_pieces(node)
        node.parts.map do |part|
          case part
          when Prism::StringNode then [:text, part.unescaped]
          when Prism::EmbeddedStatementsNode
            body = part.statements&.body || []
            fail!("several statements in \#{}", part) if body.size > 1
            body.empty? ? [:text, ""] : [:exp, to_s(body[0])]
          else
            fail!("#{part.type} in a string", part)
          end
        end
      end

      # A plain local variable is written inside the string ("$x");
      # anything else is joined with `.`.
      def interp_string(node, suffix = "")
        pieces = interp_pieces(node)
        pieces << [:text, suffix] unless suffix.empty?
        segments = []
        pieces.each_with_index do |(kind, v), i|
          if kind == :text
            text = perl_str(v)[1..-2]
            if segments.last.is_a?(String)
              segments.last << text
            else
              segments << +text
            end
          elsif v.code =~ /\A\$\w+\z/
            nxt = pieces[i + 1]
            follow = nxt && nxt[0] == :text ? nxt[1] : ""
            code = v.code
            code = "${#{code[1..]}}" if follow =~ /\A\w/
            segments << +"" unless segments.last.is_a?(String)
            segments.last << code
            if follow =~ /\A(\[|\{|->|::)/
              pieces[i + 1] = [:text, follow]
              segments.last << "\\"
            end
          else
            segments << v
          end
        end
        segments = [+""] if segments.empty?
        parts = segments.map { |s| s.is_a?(String) ? "\"#{s}\"" : paren(s, ADD + 1) }
        parts = parts.reject { |p| p == '""' } if parts.size > 1
        Exp.new(parts.join(" . "), parts.size > 1 ? ADD : ATOM)
      end

      # Ruby's to_s, as a Perl string expression.
      def to_s(node)
        t = type(node)
        e = expr(node)
        if Type.nullable?(t)
          inner = Type.without_nil(t)
          if [Type::INT, Type::STR, Type::SYM, Type::PL].include?(inner)
            return Exp.new("#{paren(e, OR + 1)} // \"\"", OR)
          end
          fail!("nil or #{Type.show(inner)} shown as text", node) unless plain?(node)
          shown = to_s_of(inner, e, node)
          return Exp.new("defined(#{e.code}) ? #{shown.code} : \"\"", COND)
        end
        to_s_of(t, e, node)
      end

      def to_s_of(t, e, node)
        case t
        when Type::INT, Type::STR, Type::SYM, Type::PL then e
        when Type::FLOAT then Exp.new("#{helper(:rb_fstr)}(#{e.code})", ATOM)
        when Type::BOOL then Exp.new("#{paren(e, COND + 1)} ? \"true\" : \"false\"", COND)
        when Type::NIL then Exp.new('""', ATOM)
        when Type::CLS then e
        else
          return inspect_of(t, e, node) if Type.array?(t) || Type.hash?(t)
          return obj_method(t, e, :to_s, node) if Type.obj?(t)
          fail!("#{Type.show(t)} shown as text", node)
        end
      end

      # A variable: reading it twice is the same as reading it once.
      def plain?(node)
        node.is_a?(Prism::LocalVariableReadNode) || node.is_a?(Prism::InstanceVariableReadNode)
      end

      # ---- expressions

      def paren(e, min) = e.prec < min ? "(#{e.code})" : e.code

      def binary(op, l, r, prec, right: false)
        lc = paren(l, right ? prec + 1 : prec)
        rc = paren(r, right ? prec : prec + 1)
        Exp.new("#{lc} #{op} #{rc}", prec)
      end

      def expr(node)
        case node
        when Prism::IntegerNode
          code = node.slice =~ /\A[\d_]+\z/ ? node.slice : node.value.to_s
          Exp.new(code, node.value < 0 ? UNARY : ATOM)
        when Prism::FloatNode
          code = node.slice =~ /\A[\d_.eE+-]+\z/ ? node.slice : node.value.to_s
          Exp.new(code, node.value < 0 ? UNARY : ATOM)
        when Prism::StringNode then Exp.new(perl_str(node.unescaped), ATOM)
        when Prism::SymbolNode then Exp.new(perl_str(node.unescaped), ATOM)
        when Prism::InterpolatedStringNode then interp_string(node)
        when Prism::ArrayNode
          fail!("a splat in an array literal", node) if node.elements.any? { |e| e.is_a?(Prism::SplatNode) }
          Exp.new("[" + node.elements.map { |e| paren(expr(e), ASSIGN) }.join(", ") + "]", ATOM)
        when Prism::HashNode then hash_literal(node)
        when Prism::TrueNode then Exp.new("1", ATOM)
        when Prism::FalseNode then Exp.new("0", ATOM)
        when Prism::NilNode then Exp.new("undef", ATOM)
        when Prism::ParenthesesNode
          body = node.body
          if body.is_a?(Prism::StatementsNode) && body.body.size > 1
            parts = body.body[0..-2].map { |b| stmt(b, 0).join(" ") }
            return Exp.new("do { #{parts.join(" ")} #{expr(body.body[-1]).code} }", ATOM)
          end
          expr(body.is_a?(Prism::StatementsNode) ? body.body[0] : body)
        when Prism::LocalVariableReadNode then Exp.new(pvar(node.name), ATOM)
        when Prism::GlobalVariableReadNode then Exp.new(gvar(node.name), ATOM)
        when Prism::GlobalVariableWriteNode
          Exp.new("#{gvar(node.name)} = #{paren(expr(node.value), ASSIGN)}", ASSIGN)
        when Prism::GlobalVariableOperatorWriteNode
          Exp.new("#{gvar(node.name)} #{node.binary_operator}= #{paren(expr(node.value), ASSIGN)}", ASSIGN)
        when Prism::LocalVariableWriteNode
          Exp.new("#{pvar(node.name)} = #{paren(expr(node.value), ASSIGN)}", ASSIGN)
        when Prism::LocalVariableOperatorWriteNode then Exp.new(op_assign(node), ASSIGN)
        when Prism::CallNode then call(node)
        when Prism::AndNode, Prism::OrNode then logic(node)
        when Prism::IfNode, Prism::UnlessNode then if_value(node)
        when Prism::CaseNode then case_value(node)
        when Prism::LocalVariableOrWriteNode then or_assign(node)
        when Prism::IndexOperatorWriteNode then index_op_assign(node)
        when Prism::IndexOrWriteNode then index_or_assign(node)
        else
          class_expr(node) || fail!("#{node.type.to_s.sub(/_node\z/, "")} as a value is not supported", node)
        end
      end

      def list(node)
        return list_of(node) if Type.array?(type(node))
        if node.is_a?(Prism::ArrayNode)
          "(" + node.elements.map { |e| paren(expr(e), ASSIGN) }.join(", ") + ")"
        else
          fail!("multiple assignment from this value", node)
        end
      end

      def op_assign(node, var = pvar(node.name))
        op = node.binary_operator
        cur = Type::NONE
        rt = type(node.value)
        lt = type(node)
        rhs = expr(node.value)
        if Type.stringy?(lt)
          return "#{var} .= #{paren(rhs, ASSIGN)}" if op == :+
          return "#{var} x= #{paren(rhs, ASSIGN)}" if op == :*
        end
        if lt == Type::INT && op == :/
          return "#{var} = #{helper(:rb_idiv)}(#{var}, #{paren(rhs, ASSIGN)})"
        end
        if lt == Type::INT && op == :**
          return "#{var} = int(#{var} ** #{paren(rhs, POW)})"
        end
        if Type.numeric?(lt) && %i[+ - * / %].include?(op)
          return "#{var} #{op}= #{paren(rhs, ASSIGN)}"
        end
        fail!("#{op}= on #{Type.show(lt)}", node)
      end

      def index_target(node)
        rt = type(node.receiver)
        key = expr(args(node)[0]).code
        if Type.array?(rt)
          [subscript(expr(node.receiver), "[", key, "]"), Type.elem(rt)]
        elsif Type.hash?(rt)
          [subscript(expr(node.receiver), "{", key, "}"), Type.hash_value(rt)]
        else
          fail!("[] on #{Type.show(rt)}", node)
        end
      end

      def index_op_assign(node)
        target, t = index_target(node)
        op = node.binary_operator
        rhs = paren(expr(node.value), ASSIGN)
        t = Type.without_nil(t)
        return Exp.new("#{target.code} .= #{rhs}", ASSIGN) if Type.stringy?(t) && op == :+
        fail!("#{op}= on #{Type.show(t)}", node) unless Type.numeric?(t) && %i[+ - *].include?(op)
        Exp.new("#{target.code} #{op}= #{rhs}", ASSIGN)
      end

      def index_or_assign(node)
        target, t = index_target(node)
        op = t.include?(:bool) ? "||=" : "//="
        Exp.new("#{target.code} #{op} #{paren(expr(node.value), ASSIGN)}", ASSIGN)
      end

      def logic(node)
        l = node.left
        lt = type(l)
        if node.is_a?(Prism::OrNode)
          if lt.include?(:bool) || lt == Type::PL
            return binary("||", cond(l), expr(node.right), OR)
          end
          return binary("//", expr(l), expr(node.right), OR) if lt.include?(:nil)
          return expr(l)
        end
        return binary("&&", cond(l), expr(node.right), AND) if lt.include?(:bool) || lt == Type::PL
        fail!("&& on #{Type.show(lt)}", node)
      end

      # Ruby's truth: only nil and false are false.
      def cond(node)
        # Only the truth of && / || matters here, so each side is a condition.
        case node
        when Prism::AndNode then return binary("&&", cond(node.left), cond(node.right), AND)
        when Prism::OrNode then return binary("||", cond(node.left), cond(node.right), OR)
        when Prism::ParenthesesNode
          body = node.body
          return cond(body.body[0]) if body.is_a?(Prism::StatementsNode) && body.body.size == 1
        end
        t = type(node)
        return Exp.new("0", ATOM) if t == Type::NIL
        return expr(node) if t == Type::PL || (!t.empty? && t.all? { |a| a == :bool || a == :nil })
        if t.include?(:nil) && !t.include?(:bool)
          return Exp.new("defined(#{expr(node).code})", ATOM)
        end
        if !t.empty? && !t.include?(:bool) && (plain?(node) || literal?(node))
          return Exp.new("1", ATOM)
        end
        fail!("#{Type.show(t)} as a condition", node)
      end

      def literal?(node)
        [Prism::IntegerNode, Prism::FloatNode, Prism::StringNode, Prism::SymbolNode].any? { |k| node.is_a?(k) }
      end

      # ---- calls

      def call(node)
        recv = node.receiver
        return runtime_call(node) if runtime?(recv)
        e = class_call(node)
        return e if e
        if recv.nil? && perl_sub?(node.name)
          return Exp.new("#{sub_name(node.name)}(#{rt_items(args(node))})", ATOM)
        end
        if recv.nil?
          if @types.user_method?(node.name)
            name = (@class ? "main::" : "") + sub_name(node.name)
            return Exp.new("#{name}(#{user_args(node, @types.methods[node.name])})", ATOM)
          end
          return format_call(node, "sprintf") if %i[format sprintf].include?(node.name)
          fail!("#{node.name} as a value", node) if %i[puts print].include?(node.name)
          fail!("unknown method #{node.name}", node)
        end
        if recv.is_a?(Prism::ConstantReadNode) && recv.name == :Hash && node.name == :new
          return hash_new(node)
        end
        if recv.is_a?(Prism::ConstantReadNode) && recv.name == :Math
          return Exp.new("sqrt(#{expr(args(node)[0]).code})", ATOM)
        end
        rt = type(recv)
        as = args(node)
        name = node.name
        if rt.empty?
          fail!("the type of the receiver of #{name} is unknown (a def nobody calls?)", node)
        end
        rt = Type.without_nil(rt) if Type.nullable?(rt) && !Types::NIL_AWARE.include?(name)
        return Exp.new("!defined(#{expr(recv).code})", UNARY) if name == :nil?
        if %i[== !=].include?(name) && (as[0].is_a?(Prism::NilNode) || recv.is_a?(Prism::NilNode))
          other = recv.is_a?(Prism::NilNode) ? as[0] : recv
          code = "defined(#{expr(other).code})"
          return name == :== ? Exp.new("!#{code}", UNARY) : Exp.new(code, ATOM)
        end
        if name == :!
          return Exp.new("!#{paren(cond(recv), UNARY)}", UNARY)
        end
        return block_value_call(node, rt) if node.block.is_a?(Prism::BlockNode)
        return inspect_of(rt, expr(recv), node) if name == :inspect
        return array_call(node, rt, as) if Type.array?(rt)
        return hash_call(node, rt, as) if Type.hash?(rt)
        return range_call(node, as) if rt == Type::RANGE
        if Type.numeric?(rt) || rt == Type::PL
          return numeric_call(node, rt, as)
        end
        if Type.stringy?(rt)
          return string_call(node, rt, as)
        end
        fail!("#{Type.show(rt)}##{name}", node)
      end

      NUM_OPS = { :+ => ADD, :- => ADD, :* => MUL, :% => MUL }.freeze
      REL_OPS = { :< => "<", :> => ">", :<= => "<=", :>= => ">=" }.freeze
      STR_REL_OPS = { :< => "lt", :> => "gt", :<= => "le", :>= => "ge", :== => "eq", :!= => "ne", :<=> => "cmp" }.freeze

      def numeric_call(node, rt, as)
        name = node.name
        l = expr(node.receiver)
        r = as[0] && expr(as[0])
        at = as[0] && type(as[0])
        at = Type.without_nil(at) if at && Type.nullable?(at) && !%i[== !=].include?(node.name)
        if r && at && !Type.numeric?(at) && at != Type::PL && !%i[== !=].include?(name)
          fail!("#{Type.show(rt)} #{name} #{Type.show(at)}", node)
        end
        case name
        when :+, :-, :*, :%
          binary(name.to_s, l, r, NUM_OPS[name])
        when :/
          if type(node) == Type::INT
            Exp.new("#{helper(:rb_idiv)}(#{l.code}, #{paren(r, ASSIGN)})", ATOM)
          else
            binary("/", l, r, MUL)
          end
        when :**
          pow = binary("**", l, r, POW, right: true)
          type(node) == Type::INT ? Exp.new("int(#{pow.code})", ATOM) : pow
        when :-@ then Exp.new("-#{paren(l, UNARY)}", UNARY)
        when :+@ then l
        when :<, :>, :<=, :>= then binary(REL_OPS[name], l, r, REL)
        when :==, :!=
          fail!("comparing #{Type.show(rt)} with #{Type.show(at)}", node) unless Type.numeric?(at) || at == Type::PL
          binary(name.to_s, l, r, EQ)
        when :<=> then binary("<=>", l, r, EQ)
        when :abs then Exp.new("abs(#{l.code})", ATOM)
        when :odd? then binary("!=", binary("%", l, Exp.new("2", ATOM), MUL), Exp.new("0", ATOM), EQ)
        when :even? then binary("==", binary("%", l, Exp.new("2", ATOM), MUL), Exp.new("0", ATOM), EQ)
        when :zero? then binary("==", l, Exp.new("0", ATOM), EQ)
        when :positive? then binary(">", l, Exp.new("0", ATOM), REL)
        when :negative? then binary("<", l, Exp.new("0", ATOM), REL)
        when :to_s then to_s(node.receiver)
        when :to_i then rt == Type::INT ? l : Exp.new("int(#{l.code})", ATOM)
        when :to_f then l
        when :chr then Exp.new("chr(#{l.code})", ATOM)
        when :floor, :ceil
          return l if rt == Type::INT
          @posix = true
          Exp.new("POSIX::#{name}(#{l.code})", ATOM)
        when :round then rt == Type::INT ? l : Exp.new("#{helper(:rb_round)}(#{l.code})", ATOM)
        when :fdiv then binary("/", l, r, MUL)
        when :between?
          binary("&&", binary(">=", l, r, REL), binary("<=", l, expr(as[1]), REL), AND)
        when :divmod
          fail!("divmod of floats", node) unless type(node) == Type.array(Type::INT)
          fail!("divmod on something that is not a variable", node) unless plain?(node.receiver) || literal?(node.receiver)
          Exp.new("[#{helper(:rb_idiv)}(#{l.code}, #{paren(r, ASSIGN)}), #{binary("%", l, r, MUL).code}]", ATOM)
        else
          fail!("#{Type.show(rt)}##{name}", node)
        end
      end

      # A parenthesized left side makes `x` repeat a list, so it goes
      # through scalar() instead.
      def repeat(l, r)
        left = l.prec < MUL ? "scalar(#{l.code})" : l.code
        Exp.new("#{left} x #{paren(r, MUL + 1)}", MUL)
      end

      # s =~ s/PAT//r: a copy with PAT removed.
      def subst_r(l, pat, flags)
        Exp.new("#{paren(l, UNARY + 1)} =~ s/#{pat}//#{flags}r", REL)
      end

      def regex_quote(text)
        text.gsub(%r{[\\/^$.|?*+()\[\]{}@\-]}) { |c| "\\#{c}" }.gsub("\n", "\\n").gsub("\t", "\\t")
      end

      # A value to interpolate into a regex (\Q...\E quotes it); ${\ ...}
      # interpolates an expression that is not a plain variable.
      def regex_var(e, node)
        e.code =~ /\A\$\w+\z/ ? e.code : "${\\ #{paren(e, ATOM)}}"
      end

      def string_call(node, rt, as)
        name = node.name
        l = expr(node.receiver)
        r = as[0] && expr(as[0])
        case name
        when :+ then binary(".", l, r, ADD)
        when :* then repeat(l, r)
        when :==, :!=, :<, :>, :<=, :>=, :<=>
          at = Type.without_nil(type(as[0]))
          fail!("comparing #{Type.show(rt)} with #{Type.show(at)}", node) unless Type.stringy?(at)
          binary(STR_REL_OPS[name], l, r, %i[== != <=>].include?(name) ? EQ : REL)
        when :<<
          fail!("<< on a string that is not a variable", node) unless plain?(node.receiver)
          binary(".=", l, r, ASSIGN, right: true)
        when :to_s, :to_sym then l
        when :size, :length then Exp.new("length(#{l.code})", ATOM)
        when :upcase then Exp.new("uc(#{l.code})", ATOM)
        when :downcase then Exp.new("lc(#{l.code})", ATOM)
        when :capitalize then Exp.new("ucfirst(lc(#{l.code}))", ATOM)
        when :reverse then Exp.new("scalar(reverse(#{l.code}))", ATOM)
        when :empty? then binary("eq", l, Exp.new('""', ATOM), EQ)
        when :strip then subst_r(l, '\A\s+|\s+\z', "g")
        when :lstrip then subst_r(l, '\A\s+', "")
        when :rstrip then subst_r(l, '\s+\z', "")
        when :chomp then subst_r(l, '(?:\r\n|\n|\r)\z', "")
        when :include? then binary(">=", Exp.new("index(#{l.code}, #{paren(r, ASSIGN)})", ATOM), Exp.new("0", ATOM), REL)
        when :start_with?, :end_with?
          pat = as[0].is_a?(Prism::StringNode) ? regex_quote(as[0].unescaped) : "\\Q" + regex_var(r, node) + "\\E"
          pat = name == :start_with? ? "\\A#{pat}" : "#{pat}\\z"
          Exp.new("#{paren(l, UNARY + 1)} =~ /#{pat}/", REL)
        when :split
          sep = as[0]
          if sep.nil? || (sep.is_a?(Prism::StringNode) && sep.unescaped == " ")
            Exp.new("[split(' ', #{l.code})]", ATOM)
          elsif sep.is_a?(Prism::StringNode)
            Exp.new("[split(/#{regex_quote(sep.unescaped)}/, #{l.code})]", ATOM)
          else
            fail!("split by something that is not a string literal", node)
          end
        when :chars then Exp.new("[split(//, #{l.code})]", ATOM)
        when :to_i then Exp.new("#{helper(:rb_to_i)}(#{l.code})", ATOM)
        when :to_f then Exp.new("#{helper(:rb_to_f)}(#{l.code})", ATOM)
        when :ord then Exp.new("ord(#{l.code})", ATOM)
        when :[]
          fail!("String#[] with a range", node) if as[0].is_a?(Prism::RangeNode)
          len = as[1] ? expr(as[1]).code : "1"
          Exp.new("substr(#{l.code}, #{paren(r, ASSIGN)}, #{len})", ATOM)
        when :ljust, :rjust, :center
          pad = as[1] ? paren(expr(as[1]), ASSIGN) : '" "'
          Exp.new("#{helper(:rb_just)}(#{l.code}, #{paren(r, ASSIGN)}, #{pad}, \"#{name}\")", ATOM)
        else
          fail!("#{Type.show(rt)}##{name}", node)
        end
      end

      # ---- format

      CONVERSION = /%([-+ 0#]*)(\d+|\*)?(?:\.(\d+))?([a-zA-Z%])/

      # Ruby's %s shows a value with to_s; Perl's would show 3.0 as 3, so
      # the arguments of %s go through to_s first.
      def format_call(node, fn)
        as = args(node)
        fmt = as[0]
        fail!("#{node.name} with a format that is not a string literal", node) unless fmt.is_a?(Prism::StringNode)
        fail!("#{node.name} with * widths", node) if fmt.unescaped.include?("*")
        convs = fmt.unescaped.scan(CONVERSION).map { |c| c[3] }.reject { |c| c == "%" }
        rest = as.drop(1)
        fail!("#{node.name}: #{convs.size} conversions for #{rest.size} arguments", node) unless convs.size == rest.size
        codes = rest.each_with_index.map do |a, i|
          convs[i] == "s" ? paren(to_s(a), ASSIGN) : paren(expr(a), ASSIGN)
        end
        Exp.new("#{fn}(#{[perl_str(fmt.unescaped), *codes].join(", ")})", ATOM)
      end

      # ---- defs

      def define(node, depth, m = nil)
        fail!("def is supported only at the top level", node) unless depth.zero? || m
        return perl_define(node) if m.nil? && perl_sub?(node.name)
        m ||= @types.methods[node.name]
        pad = ind(depth)
        inner = ind(depth + 1)
        p = node.parameters
        names = p ? p.requireds.map(&:name) + p.optionals.map(&:name) : []
        self_var = { instance: "$self", singleton: "$class" }[m[:kind]]
        lines = [pad + "sub #{m[:owner] ? meth_name(node.name, node) : sub_name(node.name)} {"]
        saved = [@method, @block_var]
        @method = m
        @block_var = m[:block] ? block_var_for(node) : nil
        lines << inner + "my #{@block_var} = pop;" if @block_var
        vars = [self_var, *names.map { |n| pvar(n) }].compact
        lines << inner + (vars.size == 1 ? "my (#{vars[0]}) = @_;" : "my (#{vars.join(", ")}) = @_;") unless vars.empty?
        if p
          p.optionals.each_with_index do |o, i|
            at = (self_var ? 1 : 0) + p.requireds.size + i + 1
            lines << inner + "#{pvar(o.name)} = #{expr(o.value).code} if @_ < #{at};"
          end
        end
        @ret_type = m[:ret]
        ret = returns_value? && node.name != :initialize && !node.name.to_s.end_with?("=")
        params = names + (p && p.block ? [p.block.name] : [])
        body = node.body
        body = Struct.new(:body).new([body]) if body.is_a?(Prism::BeginNode)
        lines.concat(scope_body(body, node, params, depth + 1, ret: ret))
        @ret_type = nil
        @method, @block_var = saved
        lines << pad + "}"
      end

      # A def ppism wrote from a Perl sub: _args is @_ again.
      def perl_define(node)
        @perl_sub = true
        lines = with_alias(_args: "\\@_") do
          ["sub #{sub_name(node.name)} {", *scope_body(node.body, node, [:_args], 1, ret: true), "}"]
        end
        @perl_sub = false
        lines
      end

      def returns_value?
        @ret_type && !@ret_type.empty? && @ret_type != Type::NIL
      end

      # The last statement of a def: Ruby returns its value.
      # The value of a def's (or a begin's) last statement: returned, or
      # stored in the variable a begin as a value keeps it in.
      def ret_line(code) = @sink ? "#{@sink} = #{code};" : "return #{code};"

      def ret_stmt(node, depth, declare = [])
        pad = ind(depth)
        case node
        when Prism::BeginNode then return begin_stmt(node, depth, ret: true)
        when Prism::IfNode, Prism::UnlessNode
          return if_stmt(node, depth, ret: true) unless node.is_a?(Prism::IfNode) && node.if_keyword_loc.nil?
        when Prism::CaseNode then return case_stmt(node, depth, ret: true)
        when Prism::ReturnNode then return stmt(node, depth, declare)
        when Prism::WhileNode, Prism::UntilNode
          return stmt(node, depth, declare) if never_ends?(node)
          return stmt(node, depth, declare) + [pad + ret_line("undef")]
        when Prism::LocalVariableWriteNode, Prism::LocalVariableOperatorWriteNode, Prism::LocalVariableOrWriteNode
          return stmt(node, depth, declare) + [pad + ret_line(pvar(node.name))]
        when Prism::CallNode
          if node.receiver.nil? && %i[puts print loop].include?(node.name)
            return stmt(node, depth, declare) + [pad + ret_line("undef")]
          end
          return stmt(node, depth, declare) if node.receiver.nil? && node.name == :raise
          return each_proc_ret(node, depth) if node.block.is_a?(Prism::BlockArgumentNode) && node.name == :each && node.receiver
          # each / times as the last statement: a loop, then the receiver,
          # which is what they return.
          if node.block.is_a?(Prism::BlockNode) && node.receiver && (loop = block_stmt(node, depth))
            recv = node.receiver
            fail!("#{node.name} with a block as the value of a def", node) unless plain?(recv)
            return loop + [pad + ret_line(expr(recv).code)]
          end
        when Prism::RetryNode, Prism::NextNode, Prism::BreakNode then return stmt(node, depth, declare)
        end
        return [pad + perl_return(node)] if @perl_sub
        [pad + ret_line(expr(node).code)]
      end

      def never_ends?(node)
        node.is_a?(Prism::WhileNode) && node.predicate.is_a?(Prism::TrueNode) && !breaks?(node.statements)
      end

      def breaks?(node)
        return false if node.nil?
        return true if node.is_a?(Prism::BreakNode)
        node.compact_child_nodes.any? { |c| breaks?(c) }
      end
    end
  end
end

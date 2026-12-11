module Ppism
  # Pass 1: Perl names -> Ruby names. Rewrites [:sv]/[:av]/[:hv]/[:elem]/
  # [:helem]/[:slice]/[:hslice]/[:arylen] into [:var, ruby_name, :scalar|
  # :array|:hash, line] and the subscript nodes with Ruby container names.
  # Punctuation variables become Ruby globals ($ppism_...) or [:special].
  # Subs of a package get their full name; calls are qualified to match.
  class Resolver
    SPECIAL_GLOBALS = { "@" => "$ppism_eval_error", "!" => "$ppism_errno", "," => "$ppism_ofs",
                        "\"" => "$ppism_listsep", "/" => "$ppism_irs", "\\" => "$ppism_ors",
                        ";" => "$ppism_subsep", "0" => "$ppism_program", "." => "$ppism_lineno",
                        "_" => "$ppism_topic" }

    def initialize(tree)
      @tree = tree
    end

    def self.base_name(sigil, name)
      base = name.split("::").join("__")
      base = "v_#{base}" if base[0] >= "A" && base[0] <= "Z"
      base = "#{base}_ary" if sigil == "@"
      base = "#{base}_h" if sigil == "%"
      base += "_" if Emitter::RUBY_RESERVED.include?(base)
      base
    end

    def self.sub_name(name)
      n = name
      n = "v_#{n}" if n[0] >= "A" && n[0] <= "Z"
      n += "_" if Emitter::RUBY_RESERVED.include?(n) || Emitter::RUBY_TAKEN_METHODS.include?(n)
      n
    end

    def resolve
      @globals = {}
      @fallback = {}
      @declared_globals = {}
      @package = "main"
      @user_subs = {}
      @tree => [:block, top, line]
      collect_subs(top)
      top.each { |s| collect_sub_free(s) if s in [:sub, *] }
      @scopes = [{}]
      @in_sub = false
      @package = "main"
      block = [:block, statements(top), line]
      @undeclared = {}
      @fallback.each_key { |k| @undeclared[k] = true unless @declared_globals[k] }
      block
    end

    # Ruby names of variables used without any `my` (no strict).
    def undeclared
      @undeclared
    end

    # Name a call uses -> true (a main sub, a Ruby method) or the full
    # name of a package sub ("Foo::bar", run through Runtime.call_sub).
    def user_subs
      @user_subs
    end

    private

    def collect_subs(stmts, package = "main")
      stmts.each do |s|
        case s
        in [:package, name, _] then package = name
        in [:package_block, name, [:block, body, _], _] then collect_subs(body, name)
        in [:sub, name, _, _]
          full = name.include?("::") ? name : (package == "main" ? nil : "#{package}::#{name}")
          if full
            @user_subs[full] = full
          else
            @user_subs[name] = true
          end
        else nil
        end
      end
    end

    # ---- which file-scope variables do subs use? -----------------------

    def collect_sub_free(sub)
      declared = {}
      used = {}
      sub => [:sub, _, body, _]
      walk_vars(body, declared, used)
      used.each_key { |k| @globals[k] = true unless declared[k] }
    end

    def walk_vars(n, declared, used)
      return unless n.is_a?(Array)
      case n
      in [:my | :mylist | :state, vars, _]
        vars.each { |v| declared[key_of(v)] = true }
        return
      in [:sv, "_", _] | [:av, "_", _] | [:elem | :arylen | :slice, "_", *] then nil
      in [:sv, name, _] then used["$" + name] = true
      in [:av | :elem | :arylen | :slice | :kvslice_index, name, *] then used["@" + name] = true
      in [:hv | :helem | :hslice | :kvslice, name, *] then used["%" + name] = true
      else nil
      end
      n.each { |c| walk_vars(c, declared, used) }
    end

    def key_of(v)
      case v
      in [:av, name, _] then "@" + name
      in [:hv, name, _] then "%" + name
      in [_, name, _] then "$" + name
      end
    end

    # ---- scopes ----------------------------------------------------------

    def declare(key)
      sigil = key[0]
      base = Resolver.base_name(sigil, key[1..-1])
      name = if !@in_sub && @scopes.size == 1 && @globals[key]
               @declared_globals["$#{base}"] = true
               "$#{base}"
             elsif visible?(key)
               unique(base)
             else
               base
             end
      @scopes[-1][key] = name
      name
    end

    # Names perl keeps in main whatever the package (besides those not
    # starting with a letter or _).
    MAIN_ONLY = ["ENV", "INC", "ARGV", "ARGVOUT", "SIG", "STDIN", "STDOUT", "STDERR", "_"]

    def self.main_only?(name)
      c = name[0]
      return true unless c == "_" || (c >= "a" && c <= "z") || (c >= "A" && c <= "Z")
      MAIN_ONLY.include?(name)
    end

    # The package variable a key denotes, written "$n" for main's and
    # "$Foo::n" for another package's: "::n" and "main::n" are main's, and
    # a bare name belongs to the package it is written in.
    def package_key(key)
      sigil = key[0]
      name = key[1..-1]
      name = "main" + name if name.start_with?("::")
      name = name[6..-1] if name.start_with?("main::")
      name = "#{@package}::#{name}" unless @package == "main" || name.include?("::") || Resolver.main_only?(name)
      sigil + name
    end

    # our: a lexical alias, under the name as written, of the package variable.
    def declare_our(key)
      pkey = package_key(key)
      name = "$" + Resolver.base_name(pkey[0], pkey[1..-1])
      @declared_globals[name] = true
      @scopes[-1][key] = name
      name
    end

    def declare_global(key, prefix = "")
      base = Resolver.base_name(key[0], key[1..-1])
      name = "$#{prefix}#{base}"
      @declared_globals[name] = true
      @scopes[-1][key] = name
      name
    end

    def visible?(key)
      @scopes.any? { |s| s[key] }
    end

    def unique(base)
      i = 2
      i += 1 while @scopes.any? { |s| s.values.include?("#{base}_#{i}") }
      "#{base}_#{i}"
    end

    def lookup(key)
      @scopes.reverse_each { |s| return s[key] if s[key] }
      return(@in_sub ? "_args" : "ARGV") if key == "@_"
      pkey = package_key(key)
      base = Resolver.base_name(pkey[0], pkey[1..-1])
      # Undeclared (no strict) or a file-scope variable seen from a sub.
      @fallback["$#{base}"] = true
      "$#{base}"
    end

    def lexical?(key)
      @scopes.reverse_each { |s| return !s[key].start_with?("$") if s[key] }
      false
    end

    def with_scope
      @scopes.push({})
      integer = @integer
      result = yield
      @integer = integer
      @scopes.pop
      result
    end

    INTEGER_OPS = ["+", "-", "*", "/", "%"]

    # ---- rewriting -----------------------------------------------------

    # A pragma only changes how the rest of its block is rewritten, so it
    # leaves no statement behind.
    def statements(stmts)
      out = []
      stmts.each do |s|
        if s in [:pragma, _, on, _]
          @integer = on
        else
          out << node(s)
        end
      end
      out
    end

    def scalar_node(name, l)
      return [:special, "cap", name.to_i, l] if digits?(name)
      return [:special, "cap", 0, l] if name == "&"
      return [:special, "prematch", l] if name == "`"
      return [:special, "postmatch", l] if name == "'"
      return [:var, SPECIAL_GLOBALS[name], :scalar, l] if SPECIAL_GLOBALS[name] && !@scopes.any? { |s| s["$" + name] }
      [:var, lookup("$" + name), :scalar, l]
    end

    def digits?(s)
      return false if s.empty?
      s.each_char { |c| return false unless c >= "0" && c <= "9" }
      s != "0"
    end

    def hash_name(name)
      return "#{Emitter::R}.named_caps" if name == "+"
      return "ENV" if name == "ENV"
      lookup("%" + name)
    end

    def node(n)
      return n unless n.is_a?(Array)
      case n
      in [:sv, name, line] then scalar_node(name, line)
      in [:av, name, line] then [:var, lookup("@" + name), :array, line]
      in [:hv, name, line] then [:var, hash_name(name), :hash, line]
      in [:elem, name, index, line] then [:elem, lookup("@" + name), node(index), line]
      in [:helem, name, key, line] then [:helem, hash_name(name), node(key), line]
      in [:slice, name, indexes, line] then [:slice, lookup("@" + name), node(indexes), line]
      in [:hslice, name, keys, line] then [:hslice, hash_name(name), node(keys), line]
      in [:kvslice, name, keys, line] then [:kvslice, hash_name(name), node(keys), line]
      in [:kvslice_index, name, indexes, line] then [:kvslice_index, lookup("@" + name), node(indexes), line]
      in [:arylen, name, line] then [:arylen, lookup("@" + name), line]
      # The initializer of `my $x = $x` sees the outer $x; assign handles
      # that order. Here the names are declared.
      in [(:my | :mylist) => kind, vars, line]
        [kind, vars.map { |v| [:var, declare(key_of(v)), var_kind(v), Node.line(v)] }, line]
      in [:our, vars, line]
        [:our, vars.map { |v| [:var, declare_our(key_of(v)), var_kind(v), Node.line(v)] }, line]
      in [:state, vars, line]
        prefix = "state_#{@sub_name || "main"}_"
        [:state, vars.map { |v| [:var, declare_global(key_of(v), prefix), var_kind(v), Node.line(v)] }, line]
      in [:assign, op, target, value, line]
        rhs = node(value)
        isa = (target in [:our, [only], _]) ? only : target
        return [:isa_assign, @package, rhs, line] if (isa in [:av, "ISA", _])
        op = "i#{op}" if @integer && INTEGER_OPS.include?(op[0...-1])
        [:assign, op, node(target), rhs, line]
      in [:block, stmts, line] then [:block, with_scope { statements(stmts) }, line]
      in [:binop, op, left, right, line]
        op = "i#{op}" if @integer && INTEGER_OPS.include?(op)
        [:binop, op, node(left), node(right), line]
      in [:package, name, _]
        @package = name
        n
      in [:package_block, name, block, line]
        saved = @package
        @package = name
        body = node(block)
        @package = saved
        [:package_block, name, body, line]
      in [:package_name, *, line] then [:package_name, @package, line]
      # SUPER:: is the parent of the package the call is written in; the
      # object's own class would be the wrong start (B's SUPER from a C).
      in [:method, invocant, name, args, line]
        name = "#{@package}::#{name}" if name.is_a?(String) && name.start_with?("SUPER::")
        [:method, node(invocant), name.is_a?(String) ? name : node(name), node(args), line]
      in [:class, *] then resolve_class(n)
      # :use_isa, not :isa_assign: it runs at compile time, an assignment to
      # @ISA where it stands.
      in [:use_parent, names, line] then [:use_isa, @package, [:list, names.map { |x| [:str, x, line] }, line], line]
      in [:sub, sub_name, block, line]
        was = @in_sub
        saved_name = @sub_name
        @in_sub = true
        @sub_name = sub_name.split("::").join("__")
        saved = @scopes
        @scopes = [{}]
        body = node(block)
        @scopes = saved
        @in_sub = was
        @sub_name = saved_name
        name = sub_name.include?("::") || @package == "main" ? sub_name : "#{@package}::#{sub_name}"
        [:sub, name.include?("::") ? name : Resolver.sub_name(name), body, line]
      in [:anon_sub, block, line]
        was = @in_sub
        @in_sub = true
        body = node(block)
        @in_sub = was
        [:anon_sub, body, line]
      in [:call, name, call_args, line]
        qualified = @package == "main" || name.include?("::") ? name : "#{@package}::#{name}"
        name = qualified if @user_subs[qualified].is_a?(String) && !Emitter::BUILTINS.include?(name)
        args = node(call_args)
        args += [[:str, @package, line]] if name == "bless" && args.size == 1
        [:call, name, args, line]
      in [:foreach, loop_var, items, block, line]
        list = node(items)
        with_scope do
          # Without my, the loop runs on the global (localized) unless a
          # lexical of that name is in scope. A file-scope lexical that subs
          # share is a Ruby global too; localizing it gives the same result.
          var = case loop_var
                in [:my | :mylist, *] then node(loop_var)
                in [:our, [v], _] then [:var, declare_our(key_of(v)), :scalar, Node.line(v)]
                in [:sv, "_", l] then [:var, "$ppism_topic", :scalar, l]
                in [:sv, name, l] if lexical?("$" + name) then [:var, declare("$" + name), :scalar, l]
                in [:sv, name, l] then [:var, lookup("$" + name), :scalar, l]
                end
          [:foreach, var, list, node(block), line]
        end
      in [:cfor, init, cond, step, block, line]
        with_scope { [:cfor, node(init), node(cond), node(step), node(block), line] }
      in [:if, branches, else_part, line]
        [:if, branches.map { |cond, body| [node(cond), node(body)] }, node(else_part), line]
      in [:try, block, [:sv, var_name, var_line], handler, *finally, line]
        body = node(block)
        var, caught = with_scope { [[:var, declare("$" + var_name), :scalar, var_line], node(handler)] }
        [:try, body, var, caught, *finally.map { |f| node(f) }, line]
      else
        n.map { |c| node(c) }
      end
    end

    # [:class, name, fields, members, line]; each field is
    # [ruby_local, name, kind, attrs, default].
    def resolve_class(n)
      n => [:class, class_name, [:block, stmts, _], line]
      saved = @package
      @package = class_name
      field_nodes = stmts.select { |s| s in [:field, *] }
      keys = field_nodes.map { |(_, var, _, _, _)| key_of(var) }
      members = []
      fields = nil
      in_class_scope(keys) do |names|
        fields = field_nodes.each_with_index.map do |(_, var, attrs, default, _), i|
          var => [_, var_name, _]
          [names[i], var_name, var_kind(var), attrs, default ? node(default) : nil]
        end
        stmts.each do |s|
          # The pattern first, on a line of its own: a variable it binds is
          # unknown to code written before it on the same line.
          next unless s in [:adjust, block, l]
          members << [:adjust, node(block), l]
        end
      end
      stmts.each do |s|
        next unless s in [:method_def, name, block, l]
        in_class_scope(keys) { |_names| members << [:method_def, name, node(block), l] }
      end
      stmts.each { |s| members << node(s) unless s in [:field | :adjust | :method_def, *] }
      @package = saved
      [:class, class_name, fields, members, line]
    end

    def in_class_scope(keys)
      was = @in_sub
      saved = @scopes
      @in_sub = true
      @scopes = [{ "$self" => "_self" }]
      names = keys.map { |k| declare(k) }
      result = yield names
      @scopes = saved
      @in_sub = was
      result
    end

    def var_kind(v)
      case v
      in [:av, *] then :array
      in [:hv, *] then :hash
      else :scalar
      end
    end
  end
end

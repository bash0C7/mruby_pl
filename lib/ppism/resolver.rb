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
      collect_subs(@tree[1])
      @tree[1].each { |s| collect_sub_free(s) if s[0] == :sub }
      @scopes = [{}]
      @in_sub = false
      @package = "main"
      block = [:block, statements(@tree[1]), @tree[2]]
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
        case s[0]
        when :package then package = s[1]
        when :package_block then collect_subs(s[2][1], s[1])
        when :sub
          full = s[1].include?("::") ? s[1] : (package == "main" ? nil : "#{package}::#{s[1]}")
          if full
            @user_subs[full] = full
          else
            @user_subs[s[1]] = true
          end
        end
      end
    end

    # ---- which file-scope variables do subs use? -----------------------

    def collect_sub_free(sub)
      declared = {}
      used = {}
      walk_vars(sub[2], declared, used)
      used.each_key { |k| @globals[k] = true unless declared[k] }
    end

    def walk_vars(n, declared, used)
      return unless n.is_a?(Array)
      case n[0]
      when :my, :mylist, :state
        n[1].each { |v| declared[key_of(v)] = true }
        return
      when :sv then used["$" + n[1]] = true unless n[1] == "_"
      when :av then used["@" + n[1]] = true unless n[1] == "_"
      when :hv then used["%" + n[1]] = true
      when :elem, :arylen, :slice then used["@" + n[1]] = true unless n[1] == "_"
      when :helem, :hslice, :kvslice then used["%" + n[1]] = true
      when :kvslice_index then used["@" + n[1]] = true
      end
      n.each { |c| walk_vars(c, declared, used) }
    end

    def key_of(v)
      case v[0]
      when :av then "@" + v[1]
      when :hv then "%" + v[1]
      else "$" + v[1]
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
      base = Resolver.base_name(key[0], key[1..-1])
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
        if s[0] == :pragma
          @integer = s[2]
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
      case n[0]
      when :sv then scalar_node(n[1], n[2])
      when :av then [:var, lookup("@" + n[1]), :array, n[2]]
      when :hv then [:var, hash_name(n[1]), :hash, n[2]]
      when :elem then [:elem, lookup("@" + n[1]), node(n[2]), n[3]]
      when :helem then [:helem, hash_name(n[1]), node(n[2]), n[3]]
      when :slice then [:slice, lookup("@" + n[1]), node(n[2]), n[3]]
      when :hslice then [:hslice, hash_name(n[1]), node(n[2]), n[3]]
      when :kvslice then [:kvslice, hash_name(n[1]), node(n[2]), n[3]]
      when :kvslice_index then [:kvslice_index, lookup("@" + n[1]), node(n[2]), n[3]]
      when :arylen then [:arylen, lookup("@" + n[1]), n[2]]
      when :my, :mylist
        # The initializer of `my $x = $x` sees the outer $x; assign handles
        # that order. Here the names are declared.
        [n[0], n[1].map { |v| [:var, declare(key_of(v)), var_kind(v), v[2]] }, n[2]]
      when :our
        [:our, n[1].map { |v| [:var, declare_global(key_of(v)), var_kind(v), v[2]] }, n[2]]
      when :state
        prefix = "state_#{@sub_name || "main"}_"
        [:state, n[1].map { |v| [:var, declare_global(key_of(v), prefix), var_kind(v), v[2]] }, n[2]]
      when :assign
        rhs = node(n[3])
        lhs = n[2]
        isa = lhs[0] == :our && lhs[1].size == 1 ? lhs[1][0] : lhs
        if isa[0] == :av && isa[1] == "ISA"
          return [:isa_assign, @package, rhs, n[4]]
        end
        op = @integer && INTEGER_OPS.include?(n[1][0...-1]) ? "i#{n[1]}" : n[1]
        [:assign, op, node(lhs), rhs, n[4]]
      when :block then [:block, with_scope { statements(n[1]) }, n[2]]
      when :binop
        op = @integer && INTEGER_OPS.include?(n[1]) ? "i#{n[1]}" : n[1]
        [:binop, op, node(n[2]), node(n[3]), n[4]]
      when :package
        @package = n[1]
        n
      when :package_block
        saved = @package
        @package = n[1]
        body = node(n[2])
        @package = saved
        [:package_block, n[1], body, n[3]]
      when :package_name then [:package_name, @package, n[-1]]
      # SUPER:: is the parent of the package the call is written in; the
      # object's own class would be the wrong start (B's SUPER from a C).
      when :method
        m = n.map { |c| node(c) }
        m[2] = "#{@package}::#{n[2]}" if n[2].is_a?(String) && n[2].start_with?("SUPER::")
        m
      when :class then resolve_class(n)
      # :use_isa, not :isa_assign: it runs at compile time, an assignment to
      # @ISA where it stands.
      when :use_parent then [:use_isa, @package, [:list, n[1].map { |x| [:str, x, n[2]] }, n[2]], n[2]]
      when :sub
        was = @in_sub
        saved_name = @sub_name
        @in_sub = true
        @sub_name = n[1].split("::").join("__")
        saved = @scopes
        @scopes = [{}]
        body = node(n[2])
        @scopes = saved
        @in_sub = was
        @sub_name = saved_name
        name = n[1].include?("::") || @package == "main" ? n[1] : "#{@package}::#{n[1]}"
        [:sub, name.include?("::") ? name : Resolver.sub_name(name), body, n[3]]
      when :anon_sub
        was = @in_sub
        @in_sub = true
        body = node(n[1])
        @in_sub = was
        [:anon_sub, body, n[2]]
      when :call
        name = n[1]
        qualified = @package == "main" || name.include?("::") ? name : "#{@package}::#{name}"
        name = qualified if @user_subs[qualified].is_a?(String) && !Emitter::BUILTINS.include?(name)
        args = node(n[2])
        args += [[:str, @package, n[3]]] if name == "bless" && args.size == 1
        [:call, name, args, n[3]]
      when :foreach
        list = node(n[2])
        with_scope do
          # Without my, the loop runs on the global (localized) unless a
          # lexical of that name is in scope. A file-scope lexical that subs
          # share is a Ruby global too; localizing it gives the same result.
          var = if n[1][0] == :my || n[1][0] == :mylist
                  node(n[1])
                elsif n[1][0] == :our
                  v = n[1][1][0]
                  [:var, declare_global(key_of(v)), :scalar, v[2]]
                elsif n[1][1] == "_"
                  [:var, "$ppism_topic", :scalar, n[1][2]]
                elsif lexical?("$" + n[1][1])
                  [:var, declare("$" + n[1][1]), :scalar, n[1][2]]
                else
                  [:var, lookup("$" + n[1][1]), :scalar, n[1][2]]
                end
          [:foreach, var, list, node(n[3]), n[4]]
        end
      when :cfor
        with_scope { [:cfor, node(n[1]), node(n[2]), node(n[3]), node(n[4]), n[5]] }
      when :if
        [:if, n[1].map { |c| [node(c[0]), node(c[1])] }, node(n[2]), n[3]]
      when :try
        body = node(n[1])
        rest = with_scope do
          var = [:var, declare("$" + n[2][1]), :scalar, n[2][2]]
          [var, node(n[3])]
        end
        n.size == 6 ? [:try, body, rest[0], rest[1], node(n[4]), n[5]] : [:try, body, rest[0], rest[1], n[4]]
      else
        n.map { |c| node(c) }
      end
    end

    # [:class, name, fields, members, line]; each field is
    # [ruby_local, name, kind, attrs, default].
    def resolve_class(n)
      saved = @package
      @package = n[1]
      stmts = n[2][1]
      field_nodes = stmts.select { |s| s[0] == :field }
      keys = field_nodes.map { |f| key_of(f[1]) }
      members = []
      fields = nil
      in_class_scope(keys) do |names|
        fields = field_nodes.each_with_index.map do |f, i|
          [names[i], f[1][1], var_kind(f[1]), f[2], f[3] ? node(f[3]) : nil]
        end
        stmts.each do |s|
          case s[0]
          when :field then nil
          when :adjust then members << [:adjust, node(s[1]), s[2]]
          end
        end
      end
      stmts.each do |s|
        next unless s[0] == :method_def
        in_class_scope(keys) do |_names|
          members << [:method_def, s[1], node(s[2]), s[3]]
        end
      end
      stmts.each { |s| members << node(s) unless [:field, :adjust, :method_def].include?(s[0]) }
      @package = saved
      [:class, n[1], fields, members, n[3]]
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
      case v[0]
      when :av then :array
      when :hv then :hash
      else :scalar
      end
    end
  end
end

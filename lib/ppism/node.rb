module Ppism
  # The shape of the Perl tree every parser returns (descent, Racc, Lrama):
  # a node is [kind, *fields, line], an Array rather than an object so the C
  # parser (Lrama) can build it with plain mruby calls. FIELDS names each
  # kind's fields in order; OPTIONAL is how many of the last fields a node
  # may leave out. The line is always the last element.
  module Node
    FIELDS = {
      adjust: [:block],
      and: [:left, :right],
      anon_array: [:items],
      anon_hash: [:items],
      anon_sub: [:block],
      arylen: [:name],
      aslice_ref: [:ref, :indexes],
      assign: [:op, :target, :value],
      av: [:name],
      bare_block: [:block],
      bind: [:op, :target, :pattern],
      binop: [:op, :left, :right],
      block: [:stmts],
      block_fn: [:block],
      call: [:name, :args],
      call_ref: [:code, :args],
      cfor: [:init, :cond, :step, :block],
      class: [:name, :block],
      code: [:expr],
      cond: [:cond, :then, :else],
      defer: [:block],
      deref: [:sigil, :ref],
      do_block: [:block],
      do_while: [:block, :cond],
      elem: [:name, :index],
      eval_block: [:block],
      fh: [:name],
      field: [:var, :attrs, :default],
      foreach: [:var, :list, :block],
      funcref: [:name],
      helem: [:name, :key],
      hindex: [:ref, :key],
      hslice: [:name, :keys],
      hslice_ref: [:ref, :keys],
      hv: [:name],
      if: [:branches, :else],
      index: [:ref, :index],
      interp: [:parts],
      kvslice: [:name, :keys],
      kvslice_index: [:name, :indexes],
      label: [:name, :stmt],
      last: [:label],
      list: [:items],
      local: [:targets],
      lslice: [:list, :indexes],
      match: [:pattern, :flags],
      method: [:invocant, :name, :args],
      method_def: [:name, :block],
      my: [:vars],
      mylist: [:vars],
      next: [:label],
      not: [:expr],
      num: [:value],
      or: [:left, :right],
      or_d: [:left, :right],
      our: [:vars],
      package: [:name],
      package_block: [:name, :block],
      postfix: [:op, :target],
      pragma: [:name, :on],
      qr: [:pattern, :flags],
      range: [:from, :to],
      readline: [:handle],
      redo: [:label],
      ref: [:target],
      return: [:value],
      slice: [:name, :indexes],
      state: [:vars],
      str: [:value],
      sub: [:name, :block],
      subst: [:pattern, :replacement, :flags],
      sv: [:name],
      trans: [:from, :to, :flags],
      try: [:block, :var, :handler, :finally],
      unop: [:op, :operand],
      use_parent: [:names],
      while: [:cond, :block],
      yada: [],
    }

    # last / next / redo without a label; try without finally.
    OPTIONAL = { last: 1, next: 1, redo: 1, try: 1 }

    # The tree the Resolver hands the Emitter: Perl variables have become
    # [:var, ruby_name, :scalar|:array|:hash, line] or [:special, ...], a
    # pragma has taken effect and gone, use parent is a compile-time @ISA,
    # and a class carries its fields ([ruby_local, name, kind, attrs,
    # default]) apart from its other members.
    RESOLVED = FIELDS.reject { |k, _| [:sv, :av, :hv, :pragma, :use_parent, :field].include?(k) }.merge(
      var: [:name, :kind],
      special: [:what, :index],
      isa_assign: [:package, :parents],
      use_isa: [:package, :parents],
      class: [:name, :fields, :members],
    )
    # [:special, "prematch" | "postmatch", line]; "cap" has its group.
    RESOLVED_OPTIONAL = OPTIONAL.merge(special: 1)

    # Statement kinds that give no value, so a block ending in one gives
    # none (the last statement of a sub, do or eval block).
    NOT_VALUES = [:if, :while, :cfor, :foreach, :label, :bare_block, :do_while, :return, :last,
                  :next, :redo, :package, :package_block, :yada, :try, :sub, :defer, :class,
                  :use_parent, :our, :state, :my, :mylist, :local]

    def self.line(node) = node[-1]

    # Why a node does not have its kind's shape, or nil when it does.
    def self.mismatch(node, table = FIELDS, optional = OPTIONAL)
      fields = table[node[0]]
      return "unknown kind #{node[0].inspect}" unless fields
      return "no line at the end" unless node[-1].is_a?(Integer)
      given = node.size - 2
      least = fields.size - (optional[node[0]] || 0)
      return nil if given >= least && given <= fields.size
      "#{node[0]} has #{given} fields, wants #{least == fields.size ? least : "#{least}..#{fields.size}"} (#{fields.join(", ")})"
    end
  end
end

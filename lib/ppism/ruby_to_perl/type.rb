module Ppism
  module RubyToPerl
    # A type is a frozen, sorted Array of atoms: :int :float :str :sym :bool
    # :nil :range :pl :cls, or [:array, elem] / [:hash, key, value] /
    # [:obj, class name] / [:proc, method id]. An empty Array is "nothing
    # known yet". :pl is a Perl value handed over by Ppism::Runtime (the
    # round trip), used with Perl's own semantics. :cls is a class, which
    # Perl holds as the package name.
    module Type
      NONE = [].freeze
      INT = [:int].freeze
      FLOAT = [:float].freeze
      STR = [:str].freeze
      SYM = [:sym].freeze
      BOOL = [:bool].freeze
      NIL = [:nil].freeze
      RANGE = [:range].freeze
      PL = [:pl].freeze
      CLS = [:cls].freeze

      def self.array(elem) = [[:array, elem]].freeze
      def self.hash(key, value) = [[:hash, key, value]].freeze
      def self.obj(name) = [[:obj, name]].freeze
      def self.proc(id) = [[:proc, id]].freeze

      def self.join(a, b)
        return a if b.empty? || a == b
        return b if a.empty?
        atoms = a.dup
        b.each do |atom|
          # Objects of two classes, or blocks of two methods, stay apart.
          if atom.is_a?(Array) && (atom[0] == :array || atom[0] == :hash)
            i = atoms.index { |x| x.is_a?(Array) && x[0] == atom[0] }
            if i
              old = atoms[i]
              atoms[i] = [atom[0], *old.drop(1).zip(atom.drop(1)).map { |p, q| join(p, q) }]
              next
            end
          end
          atoms << atom unless atoms.include?(atom)
        end
        # A Perl value may already be undef.
        atoms.delete(:nil) if atoms.include?(:pl)
        atoms.sort_by(&:to_s).freeze
      end

      def self.without_nil(t) = (t - [:nil]).freeze
      def self.nullable?(t) = t.include?(:nil) && t.size > 1
      def self.numeric?(t) = !t.empty? && t.all? { |a| a == :int || a == :float }
      def self.stringy?(t) = !t.empty? && t.all? { |a| a == :str || a == :sym }
      def self.array?(t) = t.size == 1 && t[0].is_a?(Array) && t[0][0] == :array
      def self.hash?(t) = t.size == 1 && t[0].is_a?(Array) && t[0][0] == :hash
      def self.elem(t) = array?(t) ? t[0][1] : NONE
      def self.hash_key(t) = hash?(t) ? t[0][1] : NONE
      def self.hash_value(t) = hash?(t) ? t[0][2] : NONE
      def self.obj?(t) = !t.empty? && t.all? { |a| a.is_a?(Array) && a[0] == :obj }
      def self.classes(t) = t.map { |a| a[1] }
      def self.proc?(t) = t.size == 1 && t[0].is_a?(Array) && t[0][0] == :proc

      def self.show(t)
        return "unknown" if t.empty?
        t.map do |a|
          next(a == :cls ? "Class" : a.to_s) unless a.is_a?(Array)
          next a[1].to_s if a[0] == :obj
          next "Proc" if a[0] == :proc
          a[0] == :array ? "Array[#{show(a[1])}]" : "Hash[#{show(a[1])} => #{show(a[2])}]"
        end.join(" | ")
      end
    end
  end
end

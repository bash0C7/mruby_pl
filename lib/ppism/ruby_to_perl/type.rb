module Ppism
  module RubyToPerl
    # A type is a frozen, sorted Array of atoms: :int :float :str :sym :bool
    # :nil :range :pl, or [:array, elem] / [:hash, key, value]. An empty Array
    # is "nothing known yet". :pl is a Perl value handed over by
    # Ppism::Runtime (the round trip), used with Perl's own semantics.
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

      def self.array(elem) = [[:array, elem]].freeze
      def self.hash(key, value) = [[:hash, key, value]].freeze

      def self.join(a, b)
        return a if b.empty? || a == b
        return b if a.empty?
        atoms = a.dup
        b.each do |atom|
          if atom.is_a?(Array)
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

      def self.show(t)
        return "unknown" if t.empty?
        t.map do |a|
          next a.to_s unless a.is_a?(Array)
          a[0] == :array ? "Array[#{show(a[1])}]" : "Hash[#{show(a[1])} => #{show(a[2])}]"
        end.join(" | ")
      end
    end
  end
end

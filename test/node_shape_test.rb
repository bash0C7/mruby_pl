require_relative "test_helper"
require_relative "parity/corpus"

# Every parser returns trees whose nodes have the shape Ppism::Node gives
# their kind, and every kind there is one some parser returns: the table
# and the parsers cannot drift apart unnoticed.
class NodeShapeTest < Minitest::Test
  # The shortest source in the suite that makes each kind.
  EXAMPLES = {
    adjust: "class P { field $x :param :reader = 0; method get { $x } ADJUST { 1 } }",
    and: "$a and\n2;",
    anon_array: "[1, 2], {a => 1}",
    anon_hash: "[1, 2], {a => 1}",
    anon_sub: "my $f = sub { 1 }",
    arylen: "$#a;",
    aslice_ref: "$r->@[0, 2], $h->@{'a'}",
    assign: "$a .= \"x\";",
    av: "\"@a\";",
    bare_block: "{ 1 } do { 2 }; eval { 3 };",
    bind: "\"hello\" =~ /ll/; print \"$`|$&|$'\\n\";\n",
    binop: "1\n+\n2;",
    block: "~0",
    block_fn: "grep /x/, @a",
    call: "&hi()",
    call_ref: "__SUB__->(1)",
    cfor: "for (;;) { last; }",
    class: "class P; field $y;",
    code: "s/(\\d)/$1*2/e",
    cond: "$a ? 1 : 2;",
    defer: "defer { 1 }",
    deref: "print \"sum=@{[ 1 + 2 ]}\\n\";\n",
    do_block: "{ 1 } do { 2 }; eval { 3 };",
    do_while: "do { 1 } while ($a); do { 2 } until $b;",
    elem: "$a[-1];",
    eval_block: "{ 1 } do { 2 }; eval { 3 };",
    fh: "printf STDOUT \"%d\\n\", 5;\n",
    field: "class P; field $y;",
    foreach: "print for 1..3;",
    funcref: "sort byn @a",
    helem: "$h{k}, $h{$x}",
    hindex: "$r->[0][1]{k}",
    hslice: "@h{word}",
    hslice_ref: "$r->@[0, 2], $h->@{'a'}",
    hv: "my %h = (a => 1)",
    if: "if ($a) { 1 }",
    index: "$m[1][0]",
    interp: "\"@a\";",
    kvslice: "%h{'a'}, %a[0]",
    kvslice_index: "%h{'a'}, %a[0]",
    label: "OUTER: while (1) { next OUTER }",
    last: "$x and last",
    list: "();",
    local: "our $x; local $y = 1; state $z;",
    lslice: "(1, 2)[0]",
    match: "/^\\d$x/",
    method: "Foo->new(1)->run",
    method_def: "class P { field $x :param :reader = 0; method get { $x } ADJUST { 1 } }",
    my: "my $x = 1;",
    mylist: "my ($x) = @_;",
    next: "while (1) { last; next; }",
    not: "!$a;",
    num: "~0",
    or: "$a or\n(\n1);",
    or_d: "$a // $b | $c << 1 & 3",
    our: "for our $x (1) { }",
    package: "package Foo; Foo::bar()",
    package_block: "print \"a\\n\"; package P { print \"b\\n\"; sub f { return \"f\" } } print \"c \", P::f(), \"\\n\";",
    postfix: "$i++;",
    pragma: "use integer; no integer;",
    qr: "qr/a/i, $o isa Foo",
    range: "(1..3);",
    readline: "my $l = <STDIN>; print STDERR \"x\"; print $fh \"y\";",
    redo: "OUTER: for my $i (1..2) { for my $j (1..2) { redo OUTER } }",
    ref: "\\$x, \\@a, \\%h, \\&f",
    return: "$x or return 0",
    slice: "@a[1, 2], @h{qw(a b)}",
    state: "our $x; local $y = 1; state $z;",
    str: "\"\";",
    sub: "my sub f { 1 }",
    subst: "s/(\\d)/$1*2/e",
    sv: "-$a;",
    trans: "$s =~ /a/i; $s !~ s/a/b/g; $s =~ tr/a-z/A-Z/;",
    try: "try { 1 } catch ($e) { 2 }",
    unop: "~0",
    use_parent: "print Kid->new->hi, \"\\n\"; package Base { sub new { return bless {}, shift } sub hi { return \"hi\" } } package Kid { use parent -norequire, \"Base\"; }",
    while: "until ($a) { 1; }",
    yada: "...",
  }

  def sources
    EXAMPLES.values + PARITY_SOURCES + Dir[File.expand_path("fixtures/*.pl", __dir__)].map { |f| File.read(f) }
  end

  def self.nodes(tree, acc = [])
    return acc unless tree.is_a?(Array)
    acc << tree if tree[0].is_a?(Symbol)
    tree.each { |c| nodes(c, acc) }
    acc
  end

  def check(parser)
    kinds = {}
    sources.each do |src|
      result = Ppism.parse(src, parser: parser)
      next unless result.success?
      NodeShapeTest.nodes(result.value).each do |n|
        kinds[n[0]] = true
        problem = Ppism::Node.mismatch(n)
        assert_nil problem, "#{parser}: #{problem} in #{n.inspect[0, 200]}\nfor: #{src}"
      end
    end
    kinds
  end

  def test_descent_trees_have_the_table_shapes_and_use_every_kind
    assert_equal Ppism::Node::FIELDS.keys.sort, check(:descent).keys.sort
  end

  def test_racc_trees_have_the_table_shapes
    skip "racc is not loaded" unless Ppism.available_parsers.include?(:racc)
    check(:racc)
  end

  # Every kind goes through the Resolver and the Emitter at least once.
  def test_every_example_converts_to_ruby
    EXAMPLES.each do |kind, src|
      Ppism.to_ruby(src)
    rescue Ppism::ParseError, NotImplementedError
      nil
    rescue => e
      flunk "#{kind}: #{e.class}: #{e.message}\nfor: #{src}"
    end
  end

  # The Resolver's tree, which the Emitter reads, has the RESOLVED shapes.
  def test_resolved_trees_have_the_resolved_shapes_and_use_every_kind
    kinds = {}
    (sources + RESOLVED_EXTRAS).each do |src|
      result = Ppism.parse(src)
      next unless result.success?
      NodeShapeTest.nodes(Ppism::Resolver.new(result.value).resolve).each do |n|
        kinds[n[0]] = true
        problem = Ppism::Node.mismatch(n, Ppism::Node::RESOLVED, Ppism::Node::RESOLVED_OPTIONAL)
        assert_nil problem, "resolved: #{problem} in #{n.inspect[0, 200]}\nfor: #{src}"
      end
    end
    assert_equal Ppism::Node::RESOLVED.keys.sort, kinds.keys.sort
  end

  # Kinds only the Resolver makes, from Perl the examples above lack.
  RESOLVED_EXTRAS = ['$x =~ /(a)/; print $1, $&, $`, $\';', "our @ISA = ('A');"]

  def test_every_example_makes_its_kind
    EXAMPLES.each do |kind, src|
      assert_includes NodeShapeTest.nodes(Ppism.parse(src).value).map(&:first), kind, src
    end
  end

  def test_lrama_trees_have_the_table_shapes_on_mruby
    out, status = run_mruby_code(<<~RUBY)
      bad = []
      #{sources.inspect}.each do |src|
        r = Ppism.parse(src, parser: :lrama)
        next unless r.success?
        stack = [r.value]
        until stack.empty?
          n = stack.pop
          next unless n.is_a?(Array)
          bad << (Ppism::Node.mismatch(n).to_s + " " + n.inspect[0, 120]) if n[0].is_a?(Symbol) && Ppism::Node.mismatch(n)
          stack.concat(n)
        end
      end
      print bad.empty? ? "ok" : bad.first(5).join("\n")
    RUBY
    assert status.success?, out
    assert_equal "ok", out
  end
end

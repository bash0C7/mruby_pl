require_relative "test_helper"

# mruby-prism-ast: PrismAST.parse on mruby hands back the tree CRuby's prism gem does.
class PrismAstTest < Minitest::Test
  def mruby(code)
    out, status = run_mruby_code(code)
    assert status.success?, out
    out
  end

  def test_parse_returns_a_program_node
    assert_equal "PrismAST::ProgramNode\ntrue\n", mruby(<<~RUBY)
      r = PrismAST.parse("1 + 2")
      p r.value.class
      p r.success?
    RUBY
  end

  def test_leaves_the_name_prism_free
    assert_equal "false\n", mruby("p Object.const_defined?(:Prism)")
  end

  def test_call_node_fields
    assert_equal "PrismAST::CallNode\n:+\n1\n[2]\n", mruby(<<~RUBY)
      call = PrismAST.parse("1 + 2").value.statements.body[0]
      p call.class
      p call.name
      p call.receiver.value
      p call.arguments.arguments.map(&:value)
    RUBY
  end

  def test_type_and_compact_child_nodes
    assert_equal ":call_node\n[:integer_node, :arguments_node]\n", mruby(<<~RUBY)
      call = PrismAST.parse("1 + 2").value.statements.body[0]
      p call.type
      p call.compact_child_nodes.map(&:type)
    RUBY
  end

  def test_strings_symbols_floats_and_locals
    assert_equal "\"a\\n\"\n\"b\"\n1.5\n[:x]\n", mruby(<<~RUBY)
      body = PrismAST.parse("x = 1.5\\n\\"a\\\\n\\"\\n:b").value
      s = body.statements.body
      p s[1].unescaped
      p s[2].unescaped
      p s[0].value.value
      p body.locals
    RUBY
  end

  def test_location_line_and_slice
    assert_equal "2\n\"foo(1)\"\n\"foo(1)\"\n", mruby(<<~RUBY)
      call = PrismAST.parse("a = 1\\nfoo(1)\\n").value.statements.body[1]
      p call.location.start_line
      p call.location.slice
      p call.slice
    RUBY
  end

  def test_optional_location_fields
    assert_equal "nil\n\"if\"\n", mruby(<<~RUBY)
      s = PrismAST.parse("y ? x : z\\nif y then x end").value.statements.body
      p s[0].if_keyword_loc
      p s[1].if_keyword_loc.slice
    RUBY
  end

  def test_flag_predicates
    assert_equal "true\nfalse\n", mruby(<<~RUBY)
      s = PrismAST.parse("1...2\\n1..2").value.statements.body
      p s[0].exclude_end?
      p s[1].exclude_end?
    RUBY
  end

  def test_negative_integer
    assert_equal "-3\n", mruby('p PrismAST.parse("-3").value.statements.body[0].value')
  end

  def test_syntax_error
    assert_equal "false\n1\ntrue\n", mruby(<<~RUBY)
      r = PrismAST.parse("def (")
      p r.success?
      p r.errors[0].location.start_line
      p r.errors[0].message.is_a?(String)
    RUBY
  end

  def test_same_object_for_the_same_node
    assert_equal "true\n", mruby(<<~RUBY)
      call = PrismAST.parse("1 + 2").value.statements.body[0]
      p call.receiver.equal?(call.receiver)
    RUBY
  end

  # The copy into Ruby objects recurses once per level; prism reads a long
  # left-leaning chain like 1+1+...+1 without recursing, so the tree can be
  # far deeper than prism's own nesting limit.
  def test_too_deep_a_tree_raises_instead_of_overflowing_the_stack
    assert_equal "RuntimeError\n", mruby(<<~RUBY)
      s = "1"
      300.times { s << "+1" }
      begin
        PrismAST.parse(s)
      rescue => e
        p e.class
      end
    RUBY
  end

  def test_a_deep_but_ordinary_tree_is_copied
    assert_equal "201\n", mruby(<<~RUBY)
      s = "1"
      200.times { s << "+1" }
      p eval(PrismAST.parse(s).value.slice)
    RUBY
  end

  def test_start_column_counts_bytes_after_non_ascii
    assert_equal "0\n4\n", mruby(<<~RUBY)
      s = PrismAST.parse("# \u3042\nfoo\nbar = 1").value.statements.body
      p s[0].location.start_column
      p s[1].value.location.start_column - 2
    RUBY
  end
end

require_relative "test_helper"

# Perl 5.38's class / field / method / ADJUST, run end to end. The host's
# perl (5.34) has no class, so the expected output is written out here.
class ClassFeatureTest < Minitest::Test
  def test_adjust_runs_after_fields_are_set
    src = 'use v5.38; class P { field $x :param = 1; method get { $x } ADJUST { $x *= 10 } } print P->new(x => 4)->get, "\n";'
    assert_equal "40\n", Ppism.capture(src)
  end

  def test_field_default_and_reader_without_adjust
    src = 'use v5.38; class Q { field $n :param :reader = 7; } print Q->new->n, " ", Q->new(n => 2)->n, "\n";'
    assert_equal "7 2\n", Ppism.capture(src)
  end
end

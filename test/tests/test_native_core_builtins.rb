require 'test_helper'

# valid(), isa(), min() and max() answer as Mongoose's $bf_layer wrappers did,
# so those wrappers and their verb call in front of every use can be dropped.
class TestNativeCoreBuiltins < Test::Unit::TestCase
  # Runs body with w, a new waif of cls, whose parent is base.
  def with_waif(body)
    simplify(command('; base = create($nothing); cls = create(base); ' \
                     'add_verb(cls, {player, "xd", "new"}, {"this", "none", "this"}); ' \
                     'set_verb_code(cls, "new", {"return new_waif();"}); ' \
                     "w = cls:new(); #{body}"))
  end

  def test_waifs_are_valid
    run_test_as('wizard') do
      assert_equal 1, with_waif('return valid(w);')
      assert_equal 0, evaluate('valid($nothing)')
      assert_equal 1, evaluate('valid(player)')
      @sock.close
    end
  end

  def test_isa_takes_a_waif_on_either_side
    run_test_as('wizard') do
      assert_equal [1, 1, 0], with_waif('return {isa(w, cls), isa(w, base), isa(w, player)};')
      assert_equal [1, 0, 1], with_waif('return {isa(cls, w), isa(base, w), isa(w, w)};')
      assert_equal E_TYPE, evaluate('isa(1, player)')
      assert_equal E_TYPE, evaluate('isa(player, 1)')
      @sock.close
    end
  end

  def test_min_and_max_of_numbers
    run_test_as('wizard') do
      assert_equal [1, 3], simplify(command('; return {min(2, 1, 3), max(2, 1, 3)};'))
      assert_equal [-1.5, 2.5], simplify(command('; return {min(2.5, -1.5), max(2.5, -1.5)};'))
      assert_equal E_TYPE, evaluate('max(1, 2.0)')
      assert_equal E_TYPE, evaluate('min(1.0, 2)')
      assert_equal E_ARGS, evaluate('max()')
      @sock.close
    end
  end

  def test_min_and_max_of_other_ordered_values
    run_test_as('wizard') do
      assert_equal %w[apple Pear], simplify(command('; return {min("Pear", "apple", "banana"), max("Pear", "apple", "banana")};'))
      assert_equal [1, 1], simplify(command('; return {min(#5, #2) == #2, max(#5, #2) == #5};'))
      assert_equal [1, 1], simplify(command('; return {min(E_PERM, E_TYPE) == E_TYPE, max(E_PERM, E_TYPE) == E_PERM};'))
      assert_equal 'only', evaluate('max("only")')
      assert_equal E_TYPE, evaluate('max("a", 1)')
      assert_equal E_TYPE, evaluate('max({1}, {2})')
      @sock.close
    end
  end
end

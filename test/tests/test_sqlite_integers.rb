require 'test_helper'

# sqlite_execute() binds MOO integers at their full 64-bit width.
class TestSqliteIntegers < Test::Unit::TestCase
  VALUES = [0, -1, 2147483647, 2147483648, -2147483649, 4294967297,
            9223372036854775807, -9223372036854775807].freeze

  def moo(code)
    simplify(command("; #{code.tr("\n", ' ')}"))
  end

  def test_bound_integers_come_back_unchanged
    run_test_as('wizard') do
      VALUES.each do |n|
        result = moo(<<~MOO)
          h = sqlite_open(":memory:");
          sqlite_query(h, "CREATE TABLE t (n INTEGER);");
          sqlite_execute(h, "INSERT INTO t VALUES (?);", {#{n}});
          r = sqlite_execute(h, "SELECT n, typeof(n), CAST(n AS TEXT) || '!' FROM t WHERE n = ?;", {#{n}});
          sqlite_close(h);
          return r;
        MOO
        assert_equal [n, 'integer', "#{n}!"], result
      end
    end
  end

  def test_a_wide_integer_does_not_match_its_low_32_bits
    run_test_as('wizard') do
      result = moo(<<~MOO)
        h = sqlite_open(":memory:");
        sqlite_query(h, "CREATE TABLE t (n INTEGER);");
        sqlite_execute(h, "INSERT INTO t VALUES (?);", {1});
        r = sqlite_execute(h, "SELECT n FROM t WHERE n = ?;", {4294967297});
        sqlite_close(h);
        return r;
      MOO
      assert_equal [], result
    end
  end
end

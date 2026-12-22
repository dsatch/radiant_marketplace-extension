require "test_helper"

class ChoicesTest < Minitest::Test
  Choices = RadiantMarketplace::Choices

  def test_lists_are_kept_and_read_back
    list = ["Timber", "Timber for furniture/joinery - graded", "Kōwhai: red"]
    assert_equal list, Choices.load(Choices.dump(list))
    assert_equal ["Timber"], Choices.load(Choices.dump(["", "Timber", nil, "Timber"]))
    assert_equal [], Choices.load(Choices.dump(nil))
  end

  def test_the_old_sites_columns_are_read
    assert_equal ["Rimu", "Southern beech"], Choices.load("--- \n- Rimu\n- Southern beech\n")
    assert_equal [], Choices.load("--- []\n\n")
    assert_equal [], Choices.load(nil)
    assert_equal ["Rimu", "Totara"], Choices.load("Rimu, Totara")
    assert_equal ["supplier of", "services"], Choices.load("supplier of|services")
  end

  def test_a_list_cut_short_keeps_what_it_can
    assert_equal ["Rimu", "Oak: red"], Choices.load("---\n- Rimu\n- 'Oak: red'\n- 'Elm: wy").first(2)
  end

  def test_nothing_else_is_made_from_a_column
    assert_equal [], Choices.load("--- !ruby/object:Object {}\n")
    assert_equal [], Choices.load("---\na: 1\n")
  end
end

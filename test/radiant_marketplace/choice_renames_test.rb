require "test_helper"
require "yaml"

class ChoiceRenamesTest < Minitest::Test
  include RadiantMarketplace

  def test_renames_old_supplier_of_choices
    assert_equal ["Timber", "Logs", "Structural glulam"],
                 ChoiceRenames.apply("supplier_of", ["Timber", "logs", "Structural Glulam"])
  end

  def test_renamed_choices_survive_the_next_save
    list = OptionLists.defaults[:supplier_of]
    old = ["logs", "Structural Glulam", "Trusses"]
    assert_equal ["Trusses"], list.keep(old)
    assert_equal ["Logs", "Structural glulam", "Trusses"], list.keep(ChoiceRenames.apply(:supplier_of, old))
  end

  def test_every_rename_is_to_an_item_in_the_default_list
    ChoiceRenames::RENAMES.each do |column, renames|
      items = OptionLists.defaults[column].items
      renames.each do |from, to|
        assert_includes items, to
        refute_includes items, from
      end
    end
  end

  def test_both_names_become_one
    assert_equal ["Logs", "Timber"], ChoiceRenames.apply("supplier_of", ["logs", "Timber", "Logs"])
  end

  def test_other_columns_and_empty_values_are_left_alone
    assert_equal ["logs"], ChoiceRenames.apply("buyer_of", ["logs"])
    assert_nil ChoiceRenames.apply("supplier_of", nil)
    assert_equal [], ChoiceRenames.apply("supplier_of", [])
    refute ChoiceRenames.changes?("supplier_of", ["Logs", "Timber"])
    assert ChoiceRenames.changes?("supplier_of", ["logs"])
  end

  # Adverts store each list as a YAML array (see the 2017 migration).
  def test_works_on_stored_yaml
    stored = ["Timber", "logs"].to_yaml
    assert_equal ["Timber", "Logs"].to_yaml, ChoiceRenames.apply("supplier_of", YAML.safe_load(stored)).to_yaml
  end
end

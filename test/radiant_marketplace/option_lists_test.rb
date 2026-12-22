require "test_helper"
require "json"
require "open3"
require "rbconfig"

class OptionListsTest < Minitest::Test
  include RadiantMarketplace

  # Loads the Rails 2.3 Advert model in a separate Ruby, with ActiveRecord
  # stubbed out, and reads its lists.
  def original_lists
    script = <<~RUBY
      require "json"
      class Integer; def kilobytes = self * 1024; def megabytes = self * 1024 * 1024; end
      module ActiveRecord; class Base; def self.method_missing(*) = nil; def self.respond_to_missing?(*) = true; end; end
      load #{File.expand_path("../../legacy/app/models/advert.rb", __dir__).inspect}
      puts JSON.generate(
        "categories" => Advert::CATEGORIES, "regions" => Advert::REGIONS,
        "timber_species" => Advert.timber_species_options, "timber_for_sale" => Advert.timber_for_sale_options,
        "buyer_of" => Advert.buyer_of_options, "supplier_of" => Advert.supplier_of_options,
        "services" => Advert.services_options,
        # exactly as the browse menu (_nav_menu.html.erb) builds it
        "buyer_or_supplier_of" => Advert.buyer_of_options.concat(Advert.supplier_of_options).map(&:capitalize).uniq)
    RUBY
    out, err, status = Open3.capture3(RbConfig.ruby, "-e", script)
    assert status.success?, err
    JSON.parse(out)
  end

  def test_defaults_are_the_original_lists
    original = original_lists
    original["supplier_of"] = RadiantMarketplace::ChoiceRenames.apply("supplier_of", original["supplier_of"])
    OptionLists::KEYS.each do |key|
      assert_equal original.fetch(key), OptionLists.defaults[key].items, key
    end
  end

  def test_renamed_supplier_of_items
    assert_equal [["logs", "Logs"], ["Structural Glulam", "Structural glulam"]],
                 original_lists["supplier_of"].zip(OptionLists.defaults[:supplier_of].items).reject { |a, b| a == b }
  end

  def test_browse_menu_merges_buyer_and_supplier_of_as_before
    assert_equal original_lists["buyer_or_supplier_of"], OptionLists.defaults.buyer_or_supplier_of
  end

  def test_browse_menu_merge_capitalises_and_removes_repeats
    lists = OptionLists.defaults.update(:buyer_of, items: ["timber", "Logs"]).update(:supplier_of, items: ["Timber", "kiln"])
    assert_equal ["Timber", "Logs", "Kiln"], lists.buyer_or_supplier_of
  end

  def test_default_headings
    assert_equal ["Category", "Region", "Timber species", "Timber for sale", "Buyer of", "Supplier of", "Services"],
                 OptionLists.defaults.map(&:heading)
  end

  def test_changing_a_list
    lists = OptionLists.defaults.update(:regions, heading: "State", items: ["Victoria", " Tasmania ", ""])
    assert_equal ["State", ["Victoria", "Tasmania"]], [lists[:regions].heading, lists[:regions].items]
    assert_equal OptionLists.defaults[:services], lists[:services]
    refute_equal OptionLists.defaults, lists
  end

  def test_empty_lists_are_hidden
    lists = OptionLists.defaults.update(:timber_species, items: []).update(:timber_for_sale, items: [])
    assert_equal %w[categories regions buyer_of supplier_of services], lists.visible.map(&:key)
  end

  def test_choices_no_longer_in_a_list_are_dropped
    list = OptionLists.defaults.update(:buyer_of, items: ["Timber", "Logs"])[:buyer_of]
    assert_equal ["Logs", "Timber"], list.keep(["Logs", "Firewood", "Timber"])
    assert_equal [], list.keep(nil)
    assert_equal ["Timber"], list.keep("Timber")
  end

  def test_stored_lists_round_trip
    lists = OptionLists.defaults.update(:categories, heading: "Type", items: ["For sale", "Wanted"])
    assert_equal lists, OptionLists.from_h(JSON.parse(JSON.generate(lists.to_h)))
  end

  def test_lists_not_stored_keep_their_defaults
    lists = OptionLists.from_h("regions" => { "items" => ["North", "South"] })
    assert_equal ["Region", ["North", "South"]], [lists[:regions].heading, lists[:regions].items]
    assert_equal OptionLists.defaults[:services], lists[:services]
    assert_equal OptionLists.defaults, OptionLists.from_h({})
  end

  def test_lists_are_checked
    assert_raises(ArgumentError) { OptionLists.from_h("colours" => { "items" => ["Red"] }) }
    assert_raises(ArgumentError) { OptionLists.defaults[:colours] }
    assert_raises(ArgumentError) { OptionLists.defaults.update(:regions, heading: " ") }
    error = assert_raises(ArgumentError) { OptionLists.defaults.update(:regions, items: ["Otago", "Otago "]) }
    assert_match(/Otago more than once/, error.message)
    assert_raises(ArgumentError) { OptionLists.new({}) }
  end
end

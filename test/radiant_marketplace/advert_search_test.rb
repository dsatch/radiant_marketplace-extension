require "test_helper"
require "json"
require "open3"
require "rbconfig"

class AdvertSearchTest < Minitest::Test
  include RadiantMarketplace

  CASES = [
    {}, { query: "" }, { query: "   " }, { query: "rimu" }, { query: "Rimu  slabs" },
    { query: "macrocarpa Northland sawmill" }, { query: "50% off_cut" }, { query: " kauri " },
    { sort: "title" }, { sort: "title_reversed" }, { sort: "date" }, { sort: "date_reversed" },
    { sort: "price" }, { sort: "" }, { query: "totara", sort: "title" },
    { page: "2" }, { page: "0" }, { page: "-1" }, { page: "abc" }, { page: "" }, { page: "3x" }
  ].freeze

  # Loads the Rails 2.3 controllers in a separate Ruby, with just enough
  # stubbed for them to load, and runs their index_params and
  # pagination_params on each case.
  def old_results
    script = <<~RUBY
      require "json"
      class Object; def blank? = respond_to?(:empty?) ? (respond_to?(:strip) ? strip.empty? : empty?) : !self; end
      class NilClass; def blank? = true; end
      class ReaderActionController
        def self.method_missing(*) = nil
        def self.respond_to_missing?(*) = true
        attr_accessor :params
      end
      load #{File.expand_path("../../legacy/app/controllers/marketplace_controller.rb", __dir__).inspect}
      load #{File.expand_path("../../legacy/app/controllers/adverts_controller.rb", __dir__).inspect}
      cases = JSON.parse(ARGV[0], symbolize_names: true)
      puts JSON.generate(cases.map { |params|
        controller = AdvertsController.new
        controller.params = params
        [controller.send(:index_params), controller.send(:pagination_params)]
      })
    RUBY
    out, err, status = Open3.capture3(RbConfig.ruby, "-e", script, JSON.generate(CASES))
    assert status.success?, err
    JSON.parse(out)
  end

  def test_matches_the_old_controller
    new_results = CASES.map do |params|
      [AdvertSearch.find_options(query: params[:query], sort: params[:sort]), AdvertSearch.pagination(page: params[:page])]
    end
    assert_equal old_results, JSON.parse(JSON.generate(new_results))
  end

  def test_every_word_must_match_some_field
    conditions = AdvertSearch.find_options(query: "rimu slabs")[:conditions]
    assert_equal 1 + 2 * AdvertSearch::FIELDS.size, conditions.size
    assert_equal 1, conditions.first.scan(") AND (").size
    assert_equal ["%rimu%"] * 17 + ["%slabs%"] * 17, conditions.drop(1)
    assert conditions.first.start_with?("(categories LIKE ? OR title LIKE ?")
  end

  def test_defaults
    assert_equal({ order: "adverts.updated_at DESC" }, AdvertSearch.find_options)
    assert_equal({ page: 1, per_page: 8 }, AdvertSearch.pagination)
  end
end

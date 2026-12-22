require "test_helper"
require "json"
require "open3"
require "rbconfig"

class AdvertRulesTest < Minitest::Test
  include RadiantMarketplace

  MODEL = File.expand_path("../../legacy/app/models/advert.rb", __dir__)
  CONTROLLER = File.expand_path("../../legacy/app/controllers/adverts_controller.rb", __dir__)

  BODIES = [nil, "", "Short", "x" * 78, "x" * 79, "y" * 200, "Kiln-dried rimu ā " * 6].freeze
  TITLES = [[1, nil], [12, ""], [7, "Rimu slabs"], [42, "Macrocarpa 4x2 – 50% off!"], [3, "Ōtaki kauri"]].freeze
  ADDRESSES = [
    { post_line1: "12 Mill Rd", post_line2: "", post_province: nil, post_city: "Whanganui", post_country: "New Zealand", postcode: "4500" },
    { post_line1: "  ", post_line2: "RD 2", post_province: "Taranaki", post_city: nil, post_country: "", postcode: nil },
    { post_line1: nil, post_line2: nil, post_province: nil, post_city: nil, post_country: nil, postcode: nil }
  ].freeze

  Reader = Struct.new(*AdvertRules::POSTAL_ADDRESS_FIELDS, keyword_init: true)

  # Loads the Rails 2.3 Advert model in a separate Ruby, with ActiveRecord
  # stubbed out, and runs its snippet, to_param and reader_postal_address.
  def old_results
    script = <<~RUBY
      require "json"
      class Object; def present? = !(nil? || (respond_to?(:strip) ? strip.empty? : false)); end
      class Integer; def kilobytes = self * 1024; def megabytes = self * 1024 * 1024; end
      module ActiveRecord; class Base; def self.method_missing(*) = nil; def self.respond_to_missing?(*) = true; end; end
      load #{MODEL.inspect}
      Reader = Struct.new(:post_line1, :post_line2, :post_province, :post_city, :post_country, :postcode, keyword_init: true)
      input = JSON.parse(ARGV[0])
      advert = ->(values) { Advert.allocate.tap { |a| values.each { |k, v| a.define_singleton_method(k) { v } } } }
      puts JSON.generate(
        "snippets" => input["bodies"].map { |body| advert.(body: body).snippet },
        "params" => input["titles"].map { |id, title| advert.(id: id, title: title).to_param },
        "addresses" => input["addresses"].map { |address| advert.(reader: Reader.new(**address.transform_keys(&:to_sym))).reader_postal_address })
    RUBY
    input = JSON.generate("bodies" => BODIES, "titles" => TITLES, "addresses" => ADDRESSES)
    out, err, status = Open3.capture3(RbConfig.ruby, "-E", "UTF-8:UTF-8", "-e", script, input)
    assert status.success?, err
    JSON.parse(out.force_encoding(Encoding::UTF_8))
  end

  def test_snippet_to_param_and_postal_address_match_the_old_model
    old = old_results
    assert_equal old["snippets"], BODIES.map { |body| AdvertRules.snippet(body) }
    assert_equal old["params"], TITLES.map { |id, title| AdvertRules.to_param(id, title) }
    assert_equal old["addresses"], ADDRESSES.map { |address| AdvertRules.postal_address(Reader.new(**address)) }
  end

  def test_the_old_rules_are_still_the_ones_ported
    model = File.read(MODEL)
    assert_includes model, "validates_presence_of :reader\n"
    assert_includes model, "validates_presence_of :expires_on, unless: :is_company_listing"
    assert_includes model, "validates_length_of :title, minimum: #{AdvertRules::TITLE_MINIMUM}, unless: :is_company_listing"
    assert_includes model, "validates_length_of :body, minimum: #{AdvertRules::BODY_MINIMUM}, unless: :is_company_listing"
    assert_includes model, "body.length > #{AdvertRules::SNIPPET_LENGTH}"
    assert_equal 2, File.read(CONTROLLER).scan("1.month.from_now").size
  end

  def valid = { reader: :someone, company_listing: false, expires_on: Date.new(2027, 1, 13), title: "Rimu", body: "Dry rimu slabs for sale" }

  def test_a_valid_advert
    assert_equal [], AdvertRules.errors(**valid)
  end

  def test_advert_errors
    assert_equal [[:reader, "can't be blank"]], AdvertRules.errors(**valid, reader: nil)
    assert_equal [[:expires_on, "can't be blank"]], AdvertRules.errors(**valid, expires_on: nil)
    assert_equal [[:title, "is too short (minimum is 3 characters)"]], AdvertRules.errors(**valid, title: "Ab")
    assert_equal [[:title, "is too short (minimum is 3 characters)"]], AdvertRules.errors(**valid, title: nil)
    assert_equal [], AdvertRules.errors(**valid, title: "Abc")
    assert_equal [[:body, "is too short (minimum is 15 characters)"]], AdvertRules.errors(**valid, body: "x" * 14)
    assert_equal [], AdvertRules.errors(**valid, body: "x" * 15)
    assert_equal [], AdvertRules.errors(**valid, title: "Ōta")
  end

  def test_a_company_listing_needs_only_an_owner
    assert_equal [], AdvertRules.errors(reader: :someone, company_listing: true, expires_on: nil, title: nil, body: nil)
    assert_equal [[:reader, "can't be blank"]], AdvertRules.errors(reader: nil, company_listing: true, expires_on: nil, title: nil, body: nil)
  end

  def test_second_company_listing
    assert_equal [:is_company_listing, "There is already a company listing for this reader id 42 n: 1"],
                 AdvertRules.company_listing_error(company_listing: true, reader_id: 42, existing_company_listings: 1)
    assert_nil AdvertRules.company_listing_error(company_listing: true, reader_id: 42, existing_company_listings: 0)
    assert_nil AdvertRules.company_listing_error(company_listing: false, reader_id: 42, existing_company_listings: 3)
  end

  def test_adverts_expire_a_calendar_month_later
    assert_equal Date.new(2027, 1, 13), AdvertRules.expires_on(today: Date.new(2026, 12, 13))
    assert_equal Date.new(2027, 2, 28), AdvertRules.expires_on(today: Date.new(2027, 1, 31))
    assert_equal Date.new(2028, 2, 29), AdvertRules.expires_on(today: Date.new(2028, 1, 30))
    assert_equal "Advert will expire on 2027-01-13", AdvertRules.renewed_message(Date.new(2027, 1, 13))
  end
end

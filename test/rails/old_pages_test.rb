require "rails/test_helper"
require "haml"

# Draws the old extension's pages (legacy/app/views) for the same adverts,
# and checks that the new ones show everything they did.
class OldPagesTest < ActionDispatch::IntegrationTest
  VIEWS = File.expand_path("../../legacy/app/views/adverts", __dir__)

  # What the old views asked of Rails 2.3.
  class OldPage
    include ActionView::Helpers

    def initialize(advert, others = []) = (@advert, @other_listings = advert, others)

    def draw(view, **locals)
      source = File.read("#{VIEWS}/#{view}.html.haml")
      Haml::Template.new(escape_html: false) { source }.render(self, locals)
    end

    def h(text) = ERB::Util.html_escape(text)
    def ad_type_badge(type) = "<span>#{type.titleize}</span>"
    def ensure_http(address) = address.start_with?("http://") ? address : "http://#{address}"
    def make_pretty(text) = text.gsub("\n", "<br/>")
    def advert_path(advert) = "/adverts/#{advert.to_param}"
    def image_tag(path, *) = "<img src='#{path}'>"
    def link_to(text, _url = nil, *) = "<a>#{text}</a>"
    def mail_to(address, text = address, **) = "<a>#{text}</a>"
  end

  # The old model's names for a picture and an address.
  class OldAdvert < SimpleDelegator
    Picture = Struct.new(:id) { def url(size) = "/attachments/images/#{id}/#{size}/slabs.jpg" }
    def image(size = nil) = size ? Picture.new(id).url(size) : Picture.new(id)
    def reader_physical_address = reader.physical_address
  end

  setup do
    Page.create!(title: "Home", slug: "/", breadcrumb: "Home", status_id: 100)
    @ann = reader("Ann", organisation: "Ann's Mill", region: "Otago", contact_person: "Ann Smith", phone: "03 1", fax: "03 2", mobile: "021 3",
                         website: "http://ann.example.nz", post_line1: "1 Mill Road", post_city: "Gore", postcode: "9710", physical_address: "Shed 4")
  end

  def words(html) = Nokogiri::HTML.fragment(html).text.downcase.scan(/[[:alnum:]@.'-]+/).map { _1.delete_suffix(".") }

  def assert_shows_all(old, new)
    missing = words(old).tally.reject { |word, times| words(new).count(word) >= times }
    assert_empty missing
    pictures = ->(html) { Nokogiri::HTML.fragment(html).css("img[src^='/attachments']").map { _1["src"] } }
    assert_equal pictures.(old), pictures.(new)
  end

  test "an advert, in the list and on its page" do
    other = advert("Totara posts", by: @ann)
    made = advert(by: @ann, body: "Kiln dried\n#{"long " * 30}", categories: ["timber for sale"], business_description: "Sawing", image: upload(picture_file))
    old = OldPage.new(OldAdvert.new(made), [made, other])
    get "/adverts", params: { query: "rimu" }
    assert_shows_all old.draw("_advert_line", advert: OldAdvert.new(made)), css_select("#table").to_s
    get "/adverts/#{made.to_param}"
    assert_shows_all old.draw("_advert", advert: OldAdvert.new(made)), response.body
  end

  test "a company listing, in the list and on its page" do
    made = listing(by: @ann, title: "Mill", business_description: "Sawing", timber_species: ["Rimu"], timber_for_sale: ["Slabs"], buyer_of: ["Logs"],
                   supplier_of: ["Timber"], services: ["Design"], image: upload(picture_file))
    old = OldPage.new(OldAdvert.new(made))
    get "/adverts"
    assert_shows_all old.draw("_company_listing_line", advert: OldAdvert.new(made)), css_select("#table").to_s
    get "/adverts/#{made.to_param}"
    assert_shows_all old.draw("_company_listing"), response.body
  end
end

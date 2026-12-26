require "rails/test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  setup do
    Page.create!(title: "Home", slug: "/", breadcrumb: "Home", status_id: 100)
    @ann = reader("Ann", organisation: "Ann's Mill")
    @bob = reader("Bob")
    @advert = advert(by: @ann)
    @admin, @designer, @editor = user("admin", admin: true), user("designer", designer: true), user("editor")
  end

  test "only administrators and designers, and lists only for administrators" do
    get "/admin/adverts"
    assert_redirected_to "/admin/login"
    sign_in_user @editor
    get "/admin/adverts"
    assert_redirected_to "/admin/pages"
    delete "/admin/adverts/#{@advert.id}"
    assert Advert.exists?(@advert.id)
    sign_in_user @designer
    get "/admin/adverts"
    assert_response :success
    get "/admin/marketplace_lists"
    assert_redirected_to "/admin/pages"
  end

  test "listing, showing, changing and deleting any advert" do
    sign_in_user @admin
    get "/admin/adverts"
    assert_select "nav a, #navigation a", /Marketplace/
    assert_select "#adverts td.name a", "Rimu slabs"
    get "/admin/adverts/#{@advert.id}"
    assert_select "p", /Ann/
    get "/admin/adverts/#{@advert.id}/edit"
    assert_select "input[name='advert[reader_attributes][email]']"
    patch "/admin/adverts/#{@advert.id}", params: { advert: { reader_id: @ann.id, title: "Rimu beams", expires_on: "2027-03-01", supplier_of: ["", "Logs"],
                                                              reader_attributes: { phone: "09 1", email: "new@example.nz" } } }
    assert_redirected_to "/admin/adverts"
    assert_equal ["Rimu beams", Date.new(2027, 3, 1), ["Logs"]], @advert.reload.then { [_1.title, _1.expires_on, _1.supplier_of] }
    assert_equal ["09 1", "new@example.nz"], @ann.reload.then { [_1.phone, _1.email] }
    patch "/admin/adverts/#{@advert.id}", params: { advert: { title: "x" } }
    assert_response :unprocessable_entity
    delete "/admin/adverts/#{@advert.id}"
    assert_redirected_to "/admin/adverts"
    refute Advert.exists?(@advert.id)
  end

  test "giving an advert to another reader leaves both readers' details" do
    sign_in_user @admin
    patch "/admin/adverts/#{@advert.id}", params: { advert: { reader_id: @bob.id, title: "Rimu slabs", reader_attributes: { organisation: "Ann's Mill" } } }
    assert_equal [@bob.id, nil, "Ann's Mill"], [@advert.reload.reader_id, @bob.reload.organisation, @ann.reload.organisation]
  end

  test "a designer can't change a reader's email address" do
    sign_in_user @designer
    get "/admin/adverts/#{@advert.id}/edit"
    assert_select "input[name='advert[reader_attributes][email]']", 0
    patch "/admin/adverts/#{@advert.id}", params: { advert: { reader_id: @ann.id, reader_attributes: { phone: "09 2", email: "mine@example.nz" } } }
    assert_equal ["09 2", "ann@example.nz"], @ann.reload.then { [_1.phone, _1.email] }
  end

  test "adding an advert" do
    sign_in_user @admin
    get "/admin/adverts/new"
    assert_response :success
    post "/admin/adverts", params: { advert: { reader_id: @bob.id, title: "Oak", body: "Seasoned oak boards", expires_on: "2027-01-01" } }
    assert_redirected_to "/admin/adverts"
    assert_equal @bob.id, Advert.find_by(title: "Oak").reader_id
    post "/admin/adverts", params: { advert: { title: "Oak" } }
    assert_response :unprocessable_entity
  end

  test "changing a list" do
    sign_in_user @admin
    get "/admin/marketplace_lists"
    assert_equal RadiantMarketplace::OptionLists.defaults.map(&:heading), css_select("#marketplace_lists td.name").map { _1.text.strip }
    get "/admin/marketplace_lists/regions/edit"
    assert_select "textarea", /Northland\nAuckland/
    patch "/admin/marketplace_lists/regions", params: { list: { heading: "State", items: "Victoria\r\n\r\nTasmania\r\n" } }
    assert_redirected_to "/admin/marketplace_lists"
    assert_equal ["State", %w[Victoria Tasmania]], List.all_lists[:regions].then { [_1.heading, _1.items] }
    patch "/admin/marketplace_lists/regions", params: { list: { heading: "", items: "A" } }
    assert_response :unprocessable_entity
    patch "/admin/marketplace_lists/services", params: { list: { heading: "Services", items: "A\nA" } }
    assert_response :unprocessable_entity
    assert_select "textarea", /A\nA/
    get "/admin/marketplace_lists/nonsense/edit"
    assert_redirected_to "/admin/marketplace_lists"
  end

  test "an advert keeps a region and choices that have left the lists until they're changed" do
    @ann.update!(region: "Otago")
    listing(by: @ann, services: ["Design"])
    List.create!(key: "regions", heading: "State", items: "Victoria")
    List.create!(key: "services", heading: "Services", items: "")
    sign_in @ann
    get "/adverts/edit_company_listing"
    assert_select "option[selected]", "Otago"
    assert_select "#advert_services", 0
    patch "/adverts/#{Advert.company_listings.first.to_param}", params: { advert: { business_description: "x" } }
    assert_equal ["Design"], Advert.company_listings.first.services
  end

  test "each setting has a note, and the membership manager's link to the listing is with them" do
    settings = RadiantMarketplace::Settings
    was = settings.method(:subscriptions?).unbind
    settings.define_singleton_method(:subscriptions?) { true }
    assert_equal settings::DEFINITIONS.keys + ["membership.marketplace_listing_path"], settings.shown
    settings.shown.each { |key| assert I18n.exists?("marketplace_extension.settings.#{key.split(".").last}"), key }
  ensure
    settings.define_singleton_method(:subscriptions?, was.bind(settings))
  end

  test "the settings are on the reader's settings page" do
    sign_in_user @admin
    get "/admin/reader_settings"
    assert_select "#marketplace_settings"
    get "/admin/reader_settings/edit"
    RadiantMarketplace::Settings.shown.each { |key| assert_select "[name='config[#{key}]']", { minimum: 1 }, key }
    refute_includes RadiantMarketplace::Settings.shown, "marketplace.current_subscription?"
    # Its Edit opens only this section (Dean, 26 Dec 2026).
    get "/admin/reader_settings/edit", params: { section: "marketplace" }
    assert_select "form.reader_settings fieldset", 1
    assert_select "form.reader_settings fieldset [name^='config[marketplace.']"
    put "/admin/reader_settings", params: { config: { "marketplace.member_group_ids" => "3, 4" } }
    assert_equal "3, 4", Radiant::Config["marketplace.member_group_ids"]
    put "/admin/reader_settings", params: { config: { "marketplace.member_group_ids" => "growers" } }
    Radiant::Config.initialize_cache
    assert_equal "3, 4", Radiant::Config["marketplace.member_group_ids"]
  end
end

require "rails/test_helper"

class AdvertsTest < ActionDispatch::IntegrationTest
  setup do
    Page.create!(title: "Home", slug: "/", breadcrumb: "Home", status_id: 100)
    @ann = reader("Ann", organisation: "Ann's Mill", region: "Otago", phone: "03 123")
    @bob = reader("Bob", organisation: "Bob & Co", region: "Northland")
    @sam = reader("Sam", groups: [])
  end

  def titles = css_select("b.title").map { _1.text.strip }

  test "the public sees current adverts and listings of members only" do
    advert(by: @ann)
    advert("Expired", by: @ann, expires_on: Date.current)
    advert("Lapsed", by: @sam)
    listing(by: @bob, business_description: "Sawing", services: ["Kiln drying service"])
    get "/adverts"
    assert_response :success
    assert_equal ["Ann's Mill", "Bob & Co", "Rimu slabs"].last(2).sort, titles.sort
    assert_select ".listing_title.services", "Services:"
    [Advert.find_by(title: "Expired"), Advert.find_by(title: "Lapsed")].each do |hidden|
      get "/adverts/#{hidden.to_param}"
      assert_redirected_to "/adverts"
    end
    settings("marketplace.member_group_ids" => "")
    get "/adverts"
    assert_empty titles
  end

  test "searching, sorting and paging" do
    10.times { |i| advert("Slab #{i}", by: @ann, updated_at: i.hours.ago) }
    advert("Macrocarpa beams", by: @bob, supplier_of: ["Timber"], updated_at: 1.day.ago)
    get "/adverts"
    assert_equal (0..7).map { "Slab #{_1}" }, titles
    assert_select "a[href*='page=2'][href^='/adverts?']"
    get "/adverts/index_table", params: { page: 2, sort: "date" }, headers: XHR
    assert_equal ["Slab 8", "Slab 9", "Macrocarpa beams"], titles
    assert_select "a[href^='/adverts?']"
    assert_select "form", 0
    { "northland" => ["Macrocarpa beams"], "macrocarpa timber" => ["Macrocarpa beams"], "macrocarpa otago" => [], "' OR 1=1 --" => [] }
      .each do |query, found|
        get "/adverts", params: { query: }
        assert_equal found, titles, query
      end
    get "/adverts", params: { sort: "title_reversed" }
    assert_equal "Macrocarpa beams", titles.first
    [{ page: "99999999999999999999999" }, { page: ["1"] }, { query: { a: 1 } }, { sort: "nonsense" }, { page: "-1" }].each do |odd|
      get "/adverts", params: odd
      assert_response :success, odd.inspect
    end
  end

  test "an advert's page" do
    other = advert("Totara posts", by: @ann)
    listing(by: @ann)
    made = advert("Rimu <script>", by: @ann, body: "One plank\nTwo planks <b>", categories: ["timber for sale"], image: upload(picture_file))
    @ann.update!(website: "javascript:alert(1)")
    get "/adverts/#{made.to_param}"
    assert_select "h2", "Rimu <script>"
    assert_select "script:not([src])", 0
    assert_match "One plank<br>Two planks &lt;b&gt;", response.body
    assert_select ".timber_for_sale.ad_type", "Timber For Sale"
    assert_select "a[href='http://javascript:alert(1)']"
    assert_select "a[href^='mailto:ann@example.nz']"
    assert_select "ul li a", 2
    assert_select "a[href='/adverts/#{other.to_param}']"
    @ann.update!(website: "https://ann.example.nz")
    get "/adverts/#{made.to_param}"
    assert_select "a[href='https://ann.example.nz']"
  end

  test "pictures keep their addresses, and are made to size" do
    made = advert(by: @ann, image: upload(picture_file("my slabs.jpg")))
    { "original" => [800, 400], "medium" => [640, 320], "thumb" => [120, 60] }.each do |size, measured|
      get "/attachments/images/#{made.id}/#{size}/my_slabs.jpg"
      assert_response :success
      assert_equal "image/jpeg", response.media_type
      image = Vips::Image.new_from_buffer(response.body, "")
      assert_equal measured, [image.width, image.height], size
    end
    ["#{made.id}/huge/my_slabs.jpg", "#{made.id}/thumb/other.jpg", "0/thumb/my_slabs.jpg"].each do |address|
      get "/attachments/images/#{address}"
      assert_response :not_found, address
    end
  end

  test "placing, changing, extending and deleting an advert" do
    sign_in @ann
    get "/adverts/new"
    assert_select "input[type=checkbox][name='advert[categories][]']", 4
    post "/adverts", params: { advert: { title: "Oak", body: "Seasoned oak boards", categories: ["", "timber for sale", "made up"],
                                         image: upload(picture_file) } }
    assert_redirected_to "/adverts/my_adverts"
    made = Advert.last
    assert_equal [@ann.id, ["timber for sale"], Date.current >> 1, false], [made.reader_id, made.categories, made.expires_on, made.is_company_listing]
    assert made.picture.attached?

    follow_redirect!
    assert_select ".notice", /successfully created/
    assert_select "td", "Oak"
    get "/adverts/#{made.to_param}/edit"
    assert_select "input[checked][value='timber for sale']"
    made.update_columns(expires_on: 3.days.from_now, services: ["Design"])
    patch "/adverts/#{made.to_param}", params: { advert: { title: "Old oak", categories: [""] } }
    assert_equal ["Old oak", [], ["Design"]], made.reload.then { [_1.title, _1.categories, _1.services] }
    put "/adverts/#{made.to_param}/renew"
    assert_equal Date.current >> 1, made.reload.expires_on
    delete "/adverts/#{made.to_param}"
    assert_redirected_to "/adverts/my_adverts"
    refute Advert.exists?(made.id)
  end

  test "what's wrong is said, and nothing is saved" do
    sign_in @ann
    post "/adverts", params: { advert: { title: "Ok", body: "short" } }
    assert_response :unprocessable_entity
    assert_select "#errorExplanation li", 2
    post "/adverts", params: { advert: { title: "Oak boards", body: "Seasoned oak boards", image: upload(picture_file.tap { File.write("#{FILES}/page.jpg", "<html>") } && "#{FILES}/page.jpg") } }
    assert_response :unprocessable_entity
    assert_equal 0, Advert.count
    post "/adverts"
    assert_response :unprocessable_entity
  end

  test "members change only their own adverts, and only what's on the form" do
    theirs = advert(by: @bob)
    sign_in @ann
    [[:get, "/edit"], [:patch, ""], [:put, "/renew"], [:delete, ""]].each do |method, page|
      send(method, "/adverts/#{theirs.to_param}#{page}", params: { advert: { title: "Mine now" } })
      assert_response :not_found
    end
    assert_equal "Rimu slabs", theirs.reload.title
    mine = advert("Mine", by: @ann)
    patch "/adverts/#{mine.to_param}", params: { advert: { title: "Mine still", reader_id: @bob.id, expires_on: "2099-01-01", is_company_listing: "1",
                                                           reader_attributes: { id: @bob.id, email: "x@example.nz" } } }
    mine.reload
    assert_equal ["Mine still", @ann.id, false], [mine.title, mine.reader_id, mine.is_company_listing]
    assert_operator mine.expires_on, :<, 1.year.from_now
    assert_equal ["ann@example.nz", "bob@example.nz"], [@ann, @bob].map { _1.reload.email }
  end

  test "a company listing, with the member's own contact details" do
    settings("marketplace.members_path" => "/members/membership")
    sign_in @ann
    get "/adverts/edit_company_listing"
    assert_select "input[name='advert[reader_attributes][organisation]'][value=?]", "Ann's Mill"
    assert_select "select[name='advert[reader_attributes][region]'] option[selected]", "Otago"
    assert_select "input[name='advert[reader_attributes][email]']", 0, "how they sign in, so it's changed with their password"
    assert_select "a[href='/account/preferences']", "Change the email address you sign in with"
    fields = { is_company_listing: "1", business_description: "Sawing", services: ["", "Design"],
               reader_attributes: { organisation: "Ann's New Mill", region: "", email: "new@example.nz", id: @bob.id, user_id: "1", notes: "x", website: "ann.example.nz" } }
    post "/adverts", params: { advert: fields }
    assert_redirected_to "/members/membership"
    made = Advert.last
    assert_equal [true, @ann.id, "Sawing", ["Design"], nil], [made.is_company_listing, made.reader_id, made.business_description, made.services, made.expires_on]
    assert_equal ["Ann's New Mill", "", nil, nil, "ann.example.nz"], @ann.reload.then { [_1.organisation, _1.region, _1.user_id, _1.notes, _1.website] }
    assert_equal ["Bob & Co", "ann@example.nz"], [@bob.reload.organisation, @ann.email]

    post "/adverts", params: { advert: fields }
    assert_response :unprocessable_entity
    assert_select "#errorExplanation li", "You already have a company listing."
    @ann.update_columns(surname: "")
    patch "/adverts/#{made.to_param}", params: { advert: { business_description: "Milling", reader_attributes: { phone: "09 1" } } }
    assert_response :unprocessable_entity, "the member's own details need to be right too"
    assert_equal ["Sawing", "03 123"], [made.reload.business_description, @ann.reload.phone]
    @ann.update_columns(surname: "Smith")
    patch "/adverts/#{made.to_param}", params: { advert: { business_description: "Milling", services: [""] } }
    assert_equal ["Milling", []], made.reload.then { [_1.business_description, _1.services] }
    get "/adverts/#{made.to_param}/edit"
    assert_select "textarea[name='advert[business_description]']", /Milling/
  end

  test "visitors sign in first, and other readers are told which group to join" do
    get "/adverts/my_adverts"
    assert_redirected_to "/account/login"
    delete "/adverts/#{advert(by: @ann).to_param}"
    assert_redirected_to "/account/login"
    assert_equal 1, Advert.count
    sign_in @sam
    %w[/adverts/my_adverts /adverts/new /adverts/edit_company_listing].each do |page|
      get page
      assert_match "you must belong to Timber Growers", response.body
      assert_select "form[action='/adverts']", 0
    end
    post "/adverts", params: { advert: { title: "Oak boards", body: "Seasoned oak boards" } }
    assert_equal 1, Advert.count
  end

  test "pages asked for by a script have no layout" do
    layout = Layout.create!(name: "Market", content: "<html>[<r:content />]</html>")
    settings("marketplace.layout" => layout.name)
    get "/adverts"
    assert_match "<html>[", response.body
    get "/adverts", headers: XHR
    refute_match "<html", response.body
    sign_in @ann
    %w[new my_adverts edit_company_listing].each do |page|
      get "/adverts/#{page}", headers: XHR
      assert_response :success
      refute_match "<html", response.body
    end
  end

  test "the browse menu follows the lists and its setting" do
    settings("marketplace.browse_menu?" => "true", "marketplace.join_path" => "/membership", "marketplace.members_path" => "//evil.example")
    List.create!(key: "timber_species", heading: "Wood", items: "Rimu\nSouthern beech")
    List.create!(key: "regions", heading: "Region", items: "")
    get "/adverts"
    assert_equal ["Wood", "Supplier of / Buyer of", "Timber for sale", "Services"], css_select("summary").map(&:text)
    assert_includes css_select(".browse_menu a").map { [_1.text, _1["href"]] }, ["Southern beech", "/adverts?query=Southern+beech"]
    assert_select "a[href='/membership']"
    assert_select "a[href*=evil]", 0
    settings("marketplace.browse_menu?" => "false")
    get "/adverts"
    assert_select "summary", 0
  end

  test "the tags leave a place for each page" do
    { "adverts" => "/adverts", "my_adverts" => "/adverts/my_adverts", "new_advert" => "/adverts/new",
      "edit_company_listing" => "/adverts/edit_company_listing" }.each do |name, address|
      page = Page.find_by(slug: "/")
      html = page.send(:parse, "<r:#{name} />")
      assert_includes html, %(<div id="adverts" data-marketplace-page="#{address}"><a href="#{address}">)
      assert_match %r{<script type="module" src="[^"]*marketplace[^"]*\.js"}, html
    end
  end

  test "deleting a reader deletes their adverts" do
    advert(by: @ann)
    @ann.destroy
    assert_equal 0, Advert.count
  end

  test "an unread setting shows nobody's adverts, and can't be saved" do
    advert(by: @ann)
    RadiantReader::Settings::ConfigRow.where(key: "marketplace.member_group_ids").update_all(value: "growers")
    Radiant::Config.initialize_cache
    get "/adverts"
    assert_response :success
    assert_empty titles
  end
end

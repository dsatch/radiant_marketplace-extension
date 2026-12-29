require "rails/test_helper"

class MovingTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  test "old pictures are brought in once" do
    ann = reader
    here, gone = advert(by: ann), advert("Gone", by: ann)
    here.update_columns(image_file_name: "slabs.jpg", updated_at: 1.year.ago)
    gone.update_columns(image_file_name: "gone.jpg")
    before = here.reload.updated_at
    folder = "#{FILES}/old"
    FileUtils.mkdir_p("#{folder}/#{here.id}/original")
    FileUtils.cp(picture_file, "#{folder}/#{here.id}/original/slabs.jpg")
    result = RadiantMarketplace::PictureImport.new(folder).run
    assert_equal [[here], 0, [gone]], result.to_a
    assert_equal ["image/jpeg", before], here.reload.then { [_1.image_content_type, _1.updated_at] }
    assert_equal "/attachments/images/#{here.id}/thumb/slabs.jpg", here.picture_path("thumb")
    assert_equal 1, RadiantMarketplace::PictureImport.new(folder).run.already
  end

  test "owners are emailed a week before an advert expires" do
    ann = reader("Ann", forename: "Ann", surname: "Smith")
    [6, 7, 8].each { |days| advert("In #{days} days", by: ann, expires_on: Date.current + days) }
    assert_raises(RadiantMarketplace::ExpiryReminders::NotSetUp) { RadiantMarketplace::ExpiryReminders.send_all }
    settings("email.address" => "office@example.org", "email.name" => "Growers Marketplace", "site.host" => "www.example.org")
    assert_emails(1) { RadiantMarketplace::ExpiryReminders.send_all }
    email = ActionMailer::Base.deliveries.last
    assert_equal [["ann@example.nz"], ["office@example.org"], "Your listing will expire in 7 days"], [email.to, email.from, email.subject]
    ["Dear Ann Smith,", "In 7 days", "https://www.example.org/adverts/my_adverts"].each { assert_includes email.body.to_s, _1 }
  end
end

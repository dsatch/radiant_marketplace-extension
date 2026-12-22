require "test_helper"

class LayoutSettingTest < Minitest::Test
  include RadiantMarketplace

  def test_uses_the_marketplace_layout
    assert_equal "fft", LayoutSetting.name("fft", "Members")
    assert_equal "Market", LayoutSetting.name(" Market ", "Members")
  end

  def test_falls_back_to_the_reader_layout
    assert_equal "Members", LayoutSetting.name("", "Members")
    assert_equal "Members", LayoutSetting.name(nil, "Members")
    assert_equal "Members", LayoutSetting.name("  ", "Members")
    assert_nil LayoutSetting.name(nil, nil)
  end

  # The port copies today's layout into the setting.
  def test_the_old_layout_is_the_one_in_the_advert_pages
    controller = File.read(File.expand_path("../../legacy/app/controllers/adverts_controller.rb", __dir__))
    assert_includes controller, %(radiant_layout "#{LayoutSetting::OLD_LAYOUT}")
  end
end

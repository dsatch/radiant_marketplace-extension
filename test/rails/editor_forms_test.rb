require "rails/test_helper"

# What this adds to the page editor's "Add from the site" menu.
class EditorFormsTest < ActiveSupport::TestCase
  # Stands in for the CKEditor extension, which isn't loaded with its forms here.
  class Editor
    attr_reader :forms, :lists

    def initialize = (@forms, @lists = {}, {})
    def form(name, **given) = @forms[name] = given
    def list(name, &block) = @lists[name] = block
  end

  def editor = @editor ||= Editor.new.tap { RadiantMarketplace::EditorForms.add(_1) }

  def assert_worded(name)
    words, fields = I18n.t("site_forms.#{name}"), editor.forms[name][:fields]
    assert words.values_at(:name, :about, :said).all?(String), name
    assert_equal fields.keys.sort, words[:fields].keys.sort
    fields.each { |key, field| assert_equal field[:options].keys.sort, words[:fields][key][:options].keys.sort, key if field[:options] }
  end

  test "the marketplace's form is worded, and its code shows each part" do
    assert_worded "marketplace"
    page = Page.create!(title: "Home", slug: "/", breadcrumb: "Home", status_id: 100)
    shown = editor.forms["marketplace"][:fields][:what][:options].values.map { page.send(:parse, _1) }
    assert_equal 4, shown.uniq.size
    shown.each { assert_match "data-marketplace-page", _1 }
  end
end

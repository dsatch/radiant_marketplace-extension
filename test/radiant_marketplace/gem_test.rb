require "test_helper"

# Until the first part is ported, this checks the gem loads and builds.
class GemTest < Minitest::Test
  def test_version
    assert_match(/\A\d+\.\d+\.\d+/, RadiantMarketplace::VERSION)
  end

  def test_gemspec_is_valid
    spec = Gem::Specification.load(File.expand_path("../../radiant_marketplace.gemspec", __dir__))
    spec.validate(false)
    assert_equal "radiant_marketplace", spec.name
    assert_includes spec.files, "lib/radiant_marketplace.rb"
  end
end

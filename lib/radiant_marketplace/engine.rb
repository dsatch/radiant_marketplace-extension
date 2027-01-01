require "radiant/extension"
require "radiant_marketplace/editor_forms"

module RadiantMarketplace
  # The marketplace as a Radiant extension (Rails engine): members' adverts
  # and company listings, and the r:adverts tags.
  class Engine < Rails::Engine
    include Radiant::Extension
    isolate_namespace RadiantMarketplace

    extension_name "Marketplace"
    description    "Adverts and company listings from a site's members."
    version        RadiantMarketplace::VERSION
    url            "https://github.com/dsatch/radiant_marketplace-extension"

    nav "Marketplace", after: "Readers" do |tab|
      tab.add_item "Adverts", "/admin/adverts"
      tab.add_item "Lists", "/admin/marketplace_lists"
      tab.add_item "Settings", "/admin/reader_settings"
    end

    # Ahead of Radiant's, whose last route serves every other address as a
    # page. The admin pages' are drawn among Radiant's own, for its admin
    # layout and route helpers.
    initializer "radiant_marketplace.routes" do |app|
      app.routes.prepend do
        scope path: "admin", as: "admin", module: "radiant_marketplace/admin" do
          resources :adverts
          resources :marketplace_lists, only: %i[index edit update], controller: "lists"
        end
        mount RadiantMarketplace::Engine, at: "/", as: :radiant_marketplace
      end
    end

    # Where the marketplace reaches into Radiant's and the reader
    # extension's classes, all listed here: pages gain its tags, readers
    # have adverts, and its settings are on the reader's settings page.
    config.to_prepare do
      ::Page.include(AdvertTags) unless ::Page < AdvertTags
      RadiantReader::Reader.include(ReaderAdverts) unless RadiantReader::Reader < ReaderAdverts
      Settings.register
      Engine.add_settings
      EditorForms.add
    end

    def self.add_settings(admin = ::Radiant::AdminUI.instance)
      RadiantReader::Regions.install(admin)
      folder = "radiant_marketplace/admin/reader_configuration"
      pages = admin.reader_configuration
      pages.show.add(:settings, "#{folder}/show", after: "administration") unless pages.show.settings.include?("#{folder}/show")
      pages.edit.add(:form, "#{folder}/edit") unless pages.edit.form.include?("#{folder}/edit")
    end
  end
end

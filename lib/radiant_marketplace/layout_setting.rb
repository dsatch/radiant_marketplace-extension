module RadiantMarketplace
  # The Radiant layout the marketplace's pages are shown in, from the
  # marketplace.layout setting: a layout's name, such as "fft".
  #
  # Today the advert pages name the "fft" layout in code. The port copies
  # "fft" into the setting (OLD_LAYOUT), so Specialty Timbers sees no change.
  # Left blank, the marketplace uses the reader extension's layout
  # (reader.layout), which its base controller already falls back to.
  #
  # As before, if no layout has the name, the layouts extension keeps the
  # page's own layout.
  module LayoutSetting
    SETTING = "marketplace.layout".freeze
    FALLBACK_SETTING = "reader.layout".freeze
    OLD_LAYOUT = "fft".freeze

    # The layout name to use, from the two settings' values.
    def self.name(marketplace_layout, reader_layout)
      [marketplace_layout, reader_layout].map { |value| value.to_s.strip }.find { |value| !value.empty? }
    end
  end
end

module RadiantMarketplace
  # The marketplace's settings, on the reader extension's settings page.
  module Settings
    GROUPS = MemberGroups::SETTING
    LAYOUT = LayoutSetting::SETTING

    # A list of group ids, or nothing.
    GROUP_IDS = lambda do |setting|
      MemberGroups.from_setting(setting.value)
    rescue ArgumentError
      setting.errors.add(:value, :invalid)
    end

    DEFINITIONS = {
      GROUPS => { validate_with: GROUP_IDS },
      "marketplace.current_subscription?" => { default: false },
      LAYOUT => { select_from: -> { ::Layout.all.map(&:name) }, allow_blank: true },
      "marketplace.browse_menu?" => { default: true },
      "marketplace.members_path" => {},
      "marketplace.join_path" => {}
    }.freeze

    # The membership manager's link to the company listing, which it leaves
    # for this page to show (Dean, 26 December 2026).
    LISTING_LINK = "membership.marketplace_listing_path"

    module_function

    # Only a site with the membership manager has subscriptions.
    def shown
      return DEFINITIONS.keys + [LISTING_LINK] if subscriptions?

      DEFINITIONS.keys - ["marketplace.current_subscription?"]
    end
    def subscriptions? = !!defined?(::RadiantMembershipManager::Subscription)

    def register(definitions = ::Radiant::Config.definitions)
      DEFINITIONS.each do |key, options|
        next if definitions[key] && !definitions[key].empty?

        definitions[key] = ::Radiant::Config::Definition.new(options.merge(definer: "radiant_marketplace"))
      end
    end

    def defaults = DEFINITIONS.filter_map { |key, options| [key, options[:default].to_s] unless options[:default].nil? }.to_h

    # Stores each default whose setting the site doesn't have.
    def store_defaults(table = RadiantReader::Settings::ConfigRow)
      have = table.where(key: defaults.keys).pluck(:key)
      (defaults.keys - have).each { |key| table.create!(key:, value: defaults[key]) }
    end

    # nil when it's blank.
    def [](key) = ::Radiant::Config[key].presence
    def on?(key) = ![nil, false, "false"].include?(self[key])

    def layout = LayoutSetting.name(self[LAYOUT], self[LayoutSetting::FALLBACK_SETTING])

    # With a setting that can't be read, nobody is a marketplace member.
    def member_groups
      MemberGroups.from_setting(self[GROUPS])
    rescue ArgumentError
      MemberGroups.new([])
    end

    # An address on this site, or nil.
    def path(key) = self[key]&.then { |value| value.start_with?("/") && !value.start_with?("//") ? value : nil }
  end
end

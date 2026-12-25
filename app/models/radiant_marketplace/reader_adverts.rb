module RadiantMarketplace
  # A reader's adverts, which go when the reader does. (The old extension
  # left them behind, where they showed nowhere but the admin list.)
  module ReaderAdverts
    extend ActiveSupport::Concern

    # What a company listing's form changes, all kept with the reader. Only
    # an administrator's form changes the email address: a member's own is
    # how they sign in, so they change it with their sign-in details, which
    # needs their password (Dean, 26 December 2026).
    FIELDS = %w[organisation region contact_person phone fax mobile email post_line1 post_line2 post_city post_country postcode
                physical_address website].freeze
    MEMBER_FIELDS = (FIELDS - %w[email]).freeze

    included do
      has_many :adverts, class_name: "RadiantMarketplace::Advert", dependent: :destroy
    end
  end
end

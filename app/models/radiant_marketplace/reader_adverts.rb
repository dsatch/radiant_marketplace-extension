module RadiantMarketplace
  # A reader's adverts, which go when the reader does. (The old extension
  # left them behind, where they showed nowhere but the admin list.)
  module ReaderAdverts
    extend ActiveSupport::Concern

    # What a company listing's form changes, all kept with the reader.
    FIELDS = %w[organisation region contact_person phone fax mobile email post_line1 post_line2 post_city post_country postcode
                physical_address website].freeze

    included do
      has_many :adverts, class_name: "RadiantMarketplace::Advert", dependent: :destroy
    end
  end
end

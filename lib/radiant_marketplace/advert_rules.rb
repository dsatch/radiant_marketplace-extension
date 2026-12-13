require "date"

module RadiantMarketplace
  # The advert rules, moved unchanged from the Advert model and
  # AdvertsController so they can be tested on their own. They work on
  # plain values; the port connects them to the advert record.
  module AdvertRules
    TITLE_MINIMUM = 3
    BODY_MINIMUM = 15
    SNIPPET_LENGTH = 78
    POSTAL_ADDRESS_FIELDS = %i[post_line1 post_line2 post_province post_city post_country postcode].freeze

    # The old validations, with Rails 2.3's messages:
    #   validates_presence_of :reader
    #   validates_presence_of :expires_on, unless: :is_company_listing
    #   validates_length_of :title, minimum: 3, unless: :is_company_listing
    #   validates_length_of :body, minimum: 15, unless: :is_company_listing
    # A company listing needs only an owner. A missing title or body counts
    # as too short, as it did then. Returns [field, message] pairs.
    def self.errors(reader:, company_listing:, expires_on:, title:, body:)
      errors = []
      errors << [:reader, "can't be blank"] if blank?(reader)
      unless company_listing
        errors << [:expires_on, "can't be blank"] if blank?(expires_on)
        errors << [:title, too_short(TITLE_MINIMUM)] if title.nil? || title.length < TITLE_MINIMUM
        errors << [:body, too_short(BODY_MINIMUM)] if body.nil? || body.length < BODY_MINIMUM
      end
      errors
    end

    # The old before_create check for a second company listing, given how
    # many the reader already has. Returns the error it added, or nil.
    #
    # In the old code this never stopped the save: Rails 2.3 halts a
    # before_create only when it returns false, and the check returned the
    # error list instead, after validation had already passed. Whether the
    # port should stop the save is left to decide; this only reports.
    def self.company_listing_error(company_listing:, reader_id:, existing_company_listings:)
      return unless company_listing && existing_company_listings.positive?
      [:is_company_listing,
       "There is already a company listing for this reader id #{reader_id} n: #{existing_company_listings}"]
    end

    # A new advert, and a renewed one, expire a calendar month from today
    # (1.month.from_now): 31 January runs to 28 or 29 February.
    def self.expires_on(today: Date.today)
      today >> 1
    end

    # The message shown after renewing.
    def self.renewed_message(expires_on)
      "Advert will expire on #{expires_on}"
    end

    # The old snippet: bodies over 78 characters are cut to their first 79
    # and given "...".
    def self.snippet(body)
      if body and body.length > SNIPPET_LENGTH
        body[0..SNIPPET_LENGTH]+"..."
      else
        body
      end
    end

    # The old to_param: the id and title, with every character that isn't
    # an ASCII letter or digit replaced by a hyphen.
    def self.to_param(id, title)
      "#{id}-#{title}".gsub(/[^a-zA-Z0-9]/,"-")
    end

    # The old reader_postal_address: the reader's postal lines that aren't
    # blank, joined by commas. `reader` answers the POSTAL_ADDRESS_FIELDS.
    def self.postal_address(reader)
      POSTAL_ADDRESS_FIELDS.map { |field| reader.public_send(field) }.reject { |line| blank?(line) }.join(', ')
    end

    def self.too_short(minimum) = "is too short (minimum is #{minimum} characters)"

    # Rails' blank? for the values these fields can hold.
    def self.blank?(value)
      value.nil? || value == false || (value.respond_to?(:strip) ? value.strip.empty? : (value.respond_to?(:empty?) && value.empty?))
    end
    private_class_method :too_short, :blank?
  end
end

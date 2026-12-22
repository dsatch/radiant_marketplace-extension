module RadiantMarketplace
  # The email to a member whose advert expires in a week, sent by a daily
  # task.
  module ExpiryReminders
    DAYS = 7

    class NotSetUp < StandardError; end

    module_function

    # Gives each advert emailed about, or not, to the block.
    def send_all(today: Date.current)
      raise NotSetUp, "Set email.address on the Readers settings page, and the site's address in site.host." unless sender && website

      Advert.not_company_listings.where(expires_on: today + DAYS).includes(:reader).find_each do |advert|
        next unless emailable?(advert.reader)

        ExpiryMailer.warning_email(advert).deliver_now
        yield advert, nil if block_given?
      rescue StandardError => e
        Rails.logger.error "Advert #{advert.id}'s reminder couldn't be sent: #{e.class}: #{e.message}"
        yield advert, e if block_given?
      end
    end

    def emailable?(reader) = reader&.email.present? && !placeholder?(reader.email)

    # Members without an email address are given a made-up one by the
    # membership manager.
    def placeholder?(email)
      defined?(::RadiantMembershipManager) ? ::RadiantMembershipManager.organisation.placeholder_email?(email) : false
    end

    def sender
      address = Settings["email.address"] or return
      ActionMailer::Base.email_address_with_name(address, Settings["email.name"])
    end

    # The site's address, which a task has no request to take it from.
    def website
      address = Settings["site.host"] || Settings["membership.website"] || ActionMailer::Base.default_url_options[:host]
      return if address.blank?

      address = address.chomp("/")
      address.match?(%r{\Ahttps?://}i) ? address : "https://#{address}"
    end
  end
end

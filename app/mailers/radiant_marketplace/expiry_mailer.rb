module RadiantMarketplace
  class ExpiryMailer < ActionMailer::Base
    def warning_email(advert)
      @advert = advert
      @my_adverts_url = "#{ExpiryReminders.website}#{Engine.routes.url_helpers.my_adverts_adverts_path}"
      mail(to: advert.reader.email, from: ExpiryReminders.sender, reply_to: Settings["email.address"],
           subject: t("marketplace_extension.expiry.subject", count: ExpiryReminders::DAYS))
    end
  end
end

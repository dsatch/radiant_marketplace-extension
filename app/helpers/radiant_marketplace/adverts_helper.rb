module RadiantMarketplace
  module AdvertsHelper
    # A website's address as a link can use it. Anything that isn't http or
    # https gets http:// in front.
    def website_url(address)
      address = address.to_s.strip
      address.match?(%r{\Ahttps?://}i) ? address : "http://#{address}"
    end

    # Text as typed, with its line breaks.
    def make_pretty(text) = safe_join(text.to_s.split(/\r?\n/, -1), tag.br)

    def ad_type_badge(category)
      tag.span(category.titleize, class: "#{category.downcase.tr(" ", "_")} ad_type")
    end

    # Members without an email address are given a made-up one.
    def shown_email(reader) = (reader.email if ExpiryReminders.emailable?(reader))

    def picture(advert, size)
      path = advert.picture_path(size)
      image_tag(path, alt: advert.title.to_s) if path
    end

    # A list to tick, with a blank so that ticking none clears it. A hidden
    # list, or one with nothing in it, isn't asked about.
    def choices(advert, key)
      list = lists[key]
      return if list.empty?

      boxes = list.items.map do |item|
        tag.label(safe_join([check_box_tag("advert[#{key}][]", item, advert[key].include?(item), id: nil), " ", item]),
                  style: "display: block; break-inside: avoid; font-weight: normal")
      end
      tag.fieldset(safe_join([tag.legend(list.heading), hidden_field_tag("advert[#{key}][]", "", id: nil),
                              tag.div(safe_join(boxes), style: "columns: 14em")]), class: "advert_choices", id: "advert_#{key}")
    end

    # What a member's contact details are called, and shown as.
    def contact(name, value) = (tag.p("#{t("marketplace_extension.fields.#{name}")}: #{value}") if value.present?)

    def field_label(name) = t("marketplace_extension.fields.#{name}")

    def members_link
      path = Settings.path("marketplace.members_path")
      safe_join([link_to(t("marketplace_extension.members_page"), path), tag.hr]) if path
    end

    # A button that asks first, when there's JavaScript to ask with.
    def asking_button(text, url, method:, confirm:)
      button_to text, url, method:, form: { data: { marketplace_confirm: confirm } }
    end

    def marketplace_script = javascript_include_tag("marketplace", type: "module")
  end
end

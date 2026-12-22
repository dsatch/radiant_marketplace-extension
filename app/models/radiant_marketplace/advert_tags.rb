module RadiantMarketplace
  # The tags that show the marketplace in a page. Each leaves a place that
  # marketplace.js fills from the marketplace's own pages, as the old tags
  # did with jQuery; without JavaScript, there's a link to that page.
  module AdvertTags
    include ::Radiant::Taggable

    desc %{
      Shows the marketplace's adverts and company listings, with a search.

      *Usage:*
      <pre><code><r:adverts /></code></pre>
    }
    tag("adverts") { |_tag| marketplace_place(:adverts_path, "adverts") }

    desc %{
      Shows the signed-in member's own adverts, to extend, edit and delete.

      *Usage:*
      <pre><code><r:my_adverts /></code></pre>
    }
    tag("my_adverts") { |_tag| marketplace_place(:my_adverts_adverts_path, "my_adverts") }

    desc %{
      Shows the form for a member's company listing.

      *Usage:*
      <pre><code><r:edit_company_listing /></code></pre>
    }
    tag("edit_company_listing") { |_tag| marketplace_place(:edit_company_listing_adverts_path, "company_listing") }

    desc %{
      Shows the form for a new advert.

      *Usage:*
      <pre><code><r:new_advert /></code></pre>
    }
    tag("new_advert") { |_tag| marketplace_place(:new_advert_path, "new_advert") }

    private

    def marketplace_place(route, text)
      path = Engine.routes.url_helpers.public_send(route)
      script = ActionController::Base.helpers.asset_path("marketplace.js")
      %(<div id="adverts" data-marketplace-page="#{path}"><a href="#{path}">#{ERB::Util.html_escape(I18n.t("marketplace_extension.#{text}"))}</a></div>\n) +
        %(<script type="module" src="#{script}"></script>)
    end
  end
end

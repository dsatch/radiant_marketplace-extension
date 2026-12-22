module RadiantMarketplace
  # What the marketplace's pages share, from the old MarketplaceController.
  # They're reader pages, in the layout the marketplace.layout setting
  # names, or else the reader's.
  class ApplicationController < RadiantReader::ApplicationController
    helper AdvertsHelper, ReaderLinksHelper
    helper_method :lists

    radiant_layout { Settings.layout }

    private

    # Someone who isn't a marketplace member is told which groups are, with
    # the reader extension's links to join. (The old one sent them to the
    # home page with a message.)
    def require_membership
      groups = Settings.member_groups
      return if groups.member?(current_reader.group_ids)

      @groups_with_access = RadiantReader::Group.visible_to(current_reader).where(id: groups.ids)
      raise RadiantReader::ReaderError::AccessDenied, groups.not_a_member_message(@groups_with_access.map(&:name))
    end

    def lists = @lists ||= List.all_lists

    # A page asked for by a script goes inside another, so has no layout.
    def render_page(template = action_name, **options)
      request.xhr? ? render(template, layout: false, **options) : render(template, **options)
    end
  end
end

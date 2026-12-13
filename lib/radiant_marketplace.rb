require "radiant_marketplace/version"

# The marketplace extension on its way to Rails 8. So far it holds the
# marketplace's configurable lists; the Rails 2.3 code is still alongside,
# and parts move here one at a time.
module RadiantMarketplace
end

require "radiant_marketplace/option_list"
require "radiant_marketplace/option_lists"
require "radiant_marketplace/choice_renames"
require "radiant_marketplace/member_groups"
require "radiant_marketplace/layout_setting"
require "radiant_marketplace/advert_search"
require "radiant_marketplace/advert_rules"

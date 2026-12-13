# Marketplace

A Radiant CMS extension that adds a members' marketplace to the Radiant membership manager extension. Members place adverts and a company listing; anyone can browse and search them. It is built on the Reader extension's readers and groups, and uses the membership manager to decide who may advertise.

## What it provides

- **Adverts:** a member writes a title, description and picture, and chooses from the marketplace's lists (category, timber species, timber for sale, buyer of, supplier of and services). An advert lasts a month, and the member can renew it from their adverts page.
- **A company listing:** each member can have one listing describing their business, which doesn't expire. Its contact details and region come from the member's own reader record, and editing the listing updates them.
- **Browsing and searching:** the public marketplace page lists current adverts and company listings, eight to a page, sorted by date or title. A search matches every word against the advert and the member's organisation, name, website, address and region. The browse menu offers each list's items as ready-made searches.
- **Admin:** admins and designers can view, edit and delete any advert from the Marketplace tab.

## Integration with the membership manager

- **Who may advertise:** a signed-in reader must belong to one of the marketplace's member groups, set in the `marketplace.member_group_ids` setting. Others are told which groups to join. The membership manager can add members to those groups when they pay, as Specialty Timbers does for its marketplace listing.
- **Whose adverts show:** only adverts from readers still in those groups appear, so an advert is hidden when its member's membership lapses and shows again when they rejoin.
- **Member pages:** the marketplace links to the membership manager's sign-up, account and membership details pages, and returns members there after they edit their company listing.

## Radius tags

Pages show the marketplace with these tags: `<r:adverts/>`, `<r:my_adverts/>`, `<r:new_advert/>` and `<r:edit_company_listing/>`.

The Rails 2.3 version also defined `<r:hello_or_login/>`, `<r:hello_or_blank/>` and `<r:register/>`. They link to the membership manager's pages, so they move to [the membership manager](https://github.com/dsatch/Radiant-membership-manager-extension) under the same names, and this gem won't define them; pages using them keep working on a site with the membership manager.

See the original extension's [wiki](https://github.com/nzffa/radiant-nzffa_marketplace-extension/wiki) for more on the Rails 2.3 version.

## The `rails8` branch

The port to Rails 8 starts on the `rails8` branch, as a new gem, `radiant_marketplace` (module `RadiantMarketplace`). The Rails 2.3 code is still alongside, and parts move into `lib/radiant_marketplace` one at a time, with tests.

So far it holds the marketplace's seven lists, which are hard-coded in the old `Advert` model: categories, regions, timber species, timber for sale, buyer of, supplier of and services. `RadiantMarketplace::OptionLists` lets a site change each list's heading and items; an empty list is hidden. The defaults are the old lists, with two Supplier of items renamed ("logs" to "Logs", "Structural Glulam" to "Structural glulam"), and a test checks them against the old model. `RadiantMarketplace::ChoiceRenames` is the step the port runs once to rename those choices in existing adverts, so none are lost. `OptionLists#buyer_or_supplier_of` gives the browse menu's merged "Supplier of / Buyer of" list, built as before. When an advert is next saved, any choice no longer in its list is dropped. Which lists there are, and the advert columns they fill, stay as they were. Storing the lists and editing them in the admin follow when the extension itself is ported.

`RadiantMarketplace::MemberGroups` holds the reader groups whose members may use the marketplace, from the `marketplace.member_group_ids` setting: a list of group ids, as many as a site needs. A reader in any of them may place adverts, and only their adverts are shown, as before. It replaces the two group ids the membership manager kept for the marketplace (`stnz.fft_marketplace_group_id` and `stnz.st_group_id`), which the port copies into the new setting. A reader outside the groups is told which groups to join, by name.

`RadiantMarketplace::LayoutSetting` picks the Radiant layout the marketplace's pages are shown in, from the `marketplace.layout` setting. The advert pages named the "fft" layout in code; the port copies "fft" into the setting, so nothing changes for Specialty Timbers. Left blank, the marketplace uses the reader extension's layout (`reader.layout`).

`RadiantMarketplace::AdvertSearch` is the marketplace's search, sorting and paging, moved unchanged from `AdvertsController`. Every word of a search must appear in at least one of 17 advert and member fields; results sort newest first unless another order is asked for, eight to a page. It gives the same find and paging options the controller passed to Rails, and a test runs the old controller code side by side to check they match.

`RadiantMarketplace::AdvertRules` holds the advert rules, moved unchanged from the `Advert` model and `AdvertsController`: an advert needs an owner, an expiry date, a title of at least 3 characters and a description of at least 15, while a company listing needs only an owner; adverts expire a calendar month after they're placed or renewed; plus the short preview, the advert's web address and the owner's one-line postal address. The check for a second company listing is ported too, but in the old code it never stopped the save; whether the port should is still to decide.

Run the tests with `bundle install` and `bundle exec rake`.

## License

The source code is released under the MIT license and is copyright (c) 2011-2016 NZFFA.

Created by Craig Ambrose, Robert Guthrie and Benny Degezelle.

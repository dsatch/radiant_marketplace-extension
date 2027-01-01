# Marketplace

A Radiant CMS extension that adds a members' marketplace to a site with the Reader extension. Members place adverts and a company listing; anyone can browse and search them. The reader groups decide who may advertise, and the membership manager can put paying members in those groups.

## What it provides

- **Adverts:** a member writes a title and description, adds a picture (JPEG, PNG, GIF or WebP, up to 5 MB), and chooses from the marketplace's lists (category, timber species, timber for sale, buyer of, supplier of and services). An advert lasts a month, and the member can renew it from their adverts page.
- **A company listing:** each member can have one listing describing their business, which doesn't expire. Its contact details and region come from the member's own reader record, and editing the listing updates them. The email address is shown with a link to the reader's sign-in details, where changing it needs their password.
- **Browsing and searching:** the public marketplace page lists current adverts and company listings, eight to a page, sorted by date or title. A search matches every word against the advert and the member's organisation, name, website, address and region. The browse menu offers each list's items as ready-made searches.
- **Admin:** admins and designers can view, edit and delete any advert from the Marketplace tab. A member's contact details can be changed there too; their email address needs an administrator.

## Integration with the membership manager

- **Who may advertise:** a signed-in reader must belong to one of the marketplace's member groups, set in the `marketplace.member_group_ids` setting. Others are told which groups to join. The membership manager can add members to those groups when they pay, as Specialty Timbers does for its marketplace listing.
- **Whose adverts show:** only adverts from readers still in those groups appear, so an advert is hidden when its member's membership lapses and shows again when they rejoin.
- **Member pages:** the marketplace can link to the membership manager's sign-up page, and return members to their membership page after they edit their company listing.

## Radius tags

Pages show the marketplace with these tags: `<r:adverts/>`, `<r:my_adverts/>`, `<r:new_advert/>` and `<r:edit_company_listing/>`.

With the [CKEditor extension](https://github.com/dsatch/radiant-ck_editor_filter-extension), the page editor's **Add from the site** menu has a **Marketplace** form, which writes these tags for you.

The Rails 2.3 version also defined `<r:hello_or_login/>`, `<r:hello_or_blank/>` and `<r:register/>`. They link to the membership manager's pages, so they are in [the membership manager](https://github.com/dsatch/Radiant-membership-manager-extension) now, under the same names.

See the original extension's [wiki](https://github.com/nzffa/radiant-nzffa_marketplace-extension/wiki) for more on the Rails 2.3 version.

## Setting it up

The gem is `radiant_marketplace` (module `RadiantMarketplace`), for Radiant on Rails 8. It needs the [reader extension](https://github.com/dsatch/radiant-reader-extension) and works with or without the membership manager. Pictures need libvips on the server.

1. Add the gem to the site's Gemfile.
2. Copy and run its migration: `bin/rails radiant_marketplace:install:migrations db:migrate`.
3. Set who may advertise in the reader's settings (Readers, Settings, Edit).
4. Put `<r:adverts/>` on a page, or link to `/adverts`.

### Settings

They're in the reader's settings, under "Marketplace".

| Setting | What it does |
| --- | --- |
| `marketplace.member_group_ids` | the ids of the reader groups whose members may advertise, separated by commas. None: nobody may, and no adverts show |
| `marketplace.current_subscription?` | also ask for a current subscription, not just a group. Off to begin with, and shown only with the membership manager |
| `marketplace.layout` | the Radiant layout for the marketplace's pages. Blank uses the reader's layout |
| `marketplace.browse_menu?` | show the browse menu above the adverts. On to begin with |
| `marketplace.members_path` | where members go after saving their company listing. Blank is their adverts page |
| `marketplace.join_path` | the page about joining, linked above the adverts for visitors. Blank leaves the link out |
| `membership.marketplace_listing_path` | the membership manager's own setting, shown here with it installed: the company listing page, linked after a marketplace member pays for their subscription online. Blank leaves the link out |

### Lists

Administrators change the seven lists' headings and items at Marketplace, Lists: categories, regions, timber species, timber for sale, buyer of, supplier of and services. They begin with New Zealand's regions and the old site's timber choices, so an organisation elsewhere, or not about timber, can put in its own. An empty list is hidden. An advert keeps a choice that has left its list until its owner next changes that list on it.

### Emails

`bin/rails radiant_marketplace:email_warnings`, run once a day, emails the owners of adverts that expire in a week. It needs the site's `email.address`, and its address in `site.host`.

## Moving an old site

- The migration keeps the old `adverts` table and its rows, and adds what's missing. It renames two Supplier of choices ("logs" to "Logs", "Structural Glulam" to "Structural glulam") in existing adverts, without changing their dates.
- Copy the old server's `public/attachments/images` folder across and run `bin/rails "radiant_marketplace:import_pictures[/path/to/images]"`. It only reads that folder, lists any missing pictures, and can be run again. Pictures keep their web addresses.
- Put the two group ids from `stnz.fft_marketplace_group_id` and `stnz.st_group_id` in `marketplace.member_group_ids`, and "fft" in `marketplace.layout`.
- The daily `radiant:extensions:marketplace:email_warnings` task is now `radiant_marketplace:email_warnings`.

### What's different

- Choices are tick boxes, in place of the select2 script. The pages need no jQuery or Google scripts, and work without JavaScript.
- A signed-in reader outside the member groups is told which groups to join, on the reader's own page for that, in place of being sent to the home page.
- A member who already has a company listing can't add another. The old check for this never stopped the save.
- My adverts links to the member's company listing.
- "Please Select" is no longer saved as a region, `https` website addresses work, and an advert without a picture or a contact detail leaves its place out.
- In the admin, giving an advert to another reader leaves both readers' contact details as they were.
- Deleting a reader deletes their adverts.

## Tests

`bundle install` and `bundle exec rake`. They run Radiant from its gem on an empty database. They use a temporary SQLite database. To run them on MySQL, make an empty database for each of `rake test` and `rake test:migration` and name it in `TEST_DATABASE_URL`, such as `trilogy://root@127.0.0.1/marketplace_test`. The Rails 2.3 code is in `legacy/`, and some tests run it beside the new code: the searches and rules are compared with the old ones, and the old pages are drawn for the same adverts to check that the new ones show everything they did.

## License

The source code is released under the MIT license (see [LICENSE](LICENSE)) and is copyright (c) 2011-2016 NZFFA.

Created by Craig Ambrose, Robert Guthrie and Benny Degezelle. Rails 8 version by Dean Satchell.

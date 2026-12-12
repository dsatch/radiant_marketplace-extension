# Marketplace

A Radiant CMS extension that adds reader group subscription levies and a marketplace to the NZFFA member management system. Front-end administration login is provided for each group secretary to access and edit records within group directories.

see the [wiki](https://github.com/nzffa/radiant-nzffa_marketplace-extension/wiki) for details.

## License
 
 The NZFFA radiant-nzffa_marketplace-extension source code is released under the MIT license and is copyright (c) 2011-2016 NZFFA.

## The `rails8` branch

The port to Rails 8 starts on the `rails8` branch, as a new gem, `radiant_marketplace` (module `RadiantMarketplace`). The Rails 2.3 code is still alongside, and parts move into `lib/radiant_marketplace` one at a time, with tests.

So far it holds the marketplace's seven lists, which are hard-coded in the old `Advert` model: categories, regions, timber species, timber for sale, buyer of, supplier of and services. `RadiantMarketplace::OptionLists` lets a site change each list's heading and items; an empty list is hidden. The defaults are the old lists, with two Supplier of items renamed ("logs" to "Logs", "Structural Glulam" to "Structural glulam"), and a test checks them against the old model. `RadiantMarketplace::ChoiceRenames` is the step the port runs once to rename those choices in existing adverts, so none are lost. `OptionLists#buyer_or_supplier_of` gives the browse menu's merged "Supplier of / Buyer of" list, built as before. When an advert is next saved, any choice no longer in its list is dropped. Which lists there are, and the advert columns they fill, stay as they were. Storing the lists and editing them in the admin follow when the extension itself is ported.

Run the tests with `bundle install` and `bundle exec rake`.

# Marketplace

A Radiant CMS extension that adds reader group subscription levies and a marketplace to the NZFFA member management system. Front-end administration login is provided for each group secretary to access and edit records within group directories.

see the [wiki](https://github.com/nzffa/radiant-nzffa_marketplace-extension/wiki) for details.

## License
 
 The NZFFA radiant-nzffa_marketplace-extension source code is released under the MIT license and is copyright (c) 2011-2016 NZFFA.

## The `rails8` branch

The port to Rails 8 starts on the `rails8` branch, as a new gem, `radiant_marketplace` (module `RadiantMarketplace`). So far it is only the gem's skeleton: nothing is ported yet, and the Rails 2.3 code is still alongside. Parts move into `lib/radiant_marketplace` one at a time, unchanged, with tests.

Run the tests with `bundle install` and `bundle exec rake`.

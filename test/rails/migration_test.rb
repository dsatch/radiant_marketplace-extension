require "rails/test_helper"

# Tables another extension, or the old one, has made.
class MigrationTest < ActiveSupport::TestCase
  # MySQL can't roll back a change to a table, so there these tests aren't in
  # a transaction, and have a database of their own (rake test:migration).
  self.use_transactional_tests = ActiveRecord::Base.connection.supports_ddl_transactions?

  # So each starts with none of the other's.
  setup { [Advert, RadiantReader::Membership, RadiantReader::Reader, RadiantReader::Group].each(&:delete_all) }

  test "an old site's table is kept, with its adverts, and two choices renamed" do
    connection = ActiveRecord::Base.connection
    load RadiantMarketplace::Engine.root.join("db/migrate/20261223000002_create_marketplace.rb")
    ann = reader
    connection.drop_table :adverts
    connection.drop_table :marketplace_lists
    connection.create_table(:adverts) do |t|
      t.string :title
      t.text :body
      t.string :categories, :timber_species, limit: 255
      t.string :image_file_name, :image_content_type
      t.integer :image_file_size
      t.datetime :image_updated_at
      t.timestamps null: true
      t.date :expires_on
      t.integer :reader_id
      t.boolean :is_company_listing, default: false
      t.text :timber_for_sale, :supplier_of, :buyer_of, :services, :business_description, :admin_notes
      t.boolean :ffr_contact
    end
    connection.execute("INSERT INTO adverts (title, body, categories, supplier_of, reader_id, is_company_listing, updated_at, admin_notes) VALUES " \
                       "('Old', 'Text', '--- \n- services\n', '--- \n- logs\n- Structural Glulam\n- Trusses\n', #{ann.id}, 1, '2015-01-02 03:04:05', 'note')")
    CreateMarketplace.new.up
    Advert.reset_column_information
    old = Advert.first
    assert_equal [["services"], ["Logs", "Structural glulam", "Trusses"], [], "note", Time.utc(2015, 1, 2, 3, 4, 5)],
                 [old.categories, old.supplier_of, old.services, old.admin_notes, old.updated_at]
    assert_equal :text, Advert.type_for_attribute(:timber_species).type
    many = RadiantMarketplace::OptionLists.defaults[:timber_species].items
    old.update!(timber_species: many)
    assert_equal many, old.reload.timber_species
    CreateMarketplace.new.up # again changes nothing
    assert_equal 1, Advert.count
  end

  test "with the membership manager, a current subscription can be needed" do
    ann, bob, cat = reader("Ann"), reader("Bob"), reader("Cat")
    [ann, bob, cat].each { advert(_1.name, by: _1) }
    ActiveRecord::Base.connection.create_table(:subscriptions) do |t|
      t.integer :reader_id
      t.date :begins_on, :expires_on, :cancelled_on
    end
    manager = Object.const_set(:RadiantMembershipManager, Module.new)
    manager.const_set(:Subscription, Class.new(ActiveRecord::Base) { self.table_name = "subscriptions" })
    subscribed = { reader_id: ann.id, begins_on: 1.month.ago, expires_on: Date.current }
    manager::Subscription.create!(subscribed)
    manager::Subscription.create!(subscribed.merge(reader_id: bob.id, expires_on: Date.yesterday))
    manager::Subscription.create!(subscribed.merge(reader_id: cat.id, cancelled_on: Date.yesterday))
    assert_equal 3, Advert.shown.count
    settings("marketplace.current_subscription?" => "true")
    assert_equal ["Ann"], Advert.shown.map(&:title)
    assert_includes RadiantMarketplace::Settings.shown, "marketplace.current_subscription?"
  ensure
    Object.send(:remove_const, :RadiantMembershipManager) if defined?(RadiantMembershipManager)
    ActiveRecord::Base.connection.drop_table(:subscriptions, if_exists: true)
  end
end

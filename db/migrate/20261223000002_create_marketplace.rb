# The adverts table as the old migrations (in legacy/db/migrate) left it. A
# site moving from the old extension already has it, so only what's missing
# is made. New is marketplace_lists, and the columns that held only 255
# characters hold more. The reader's contact columns were the sites' own.
class CreateMarketplace < ActiveRecord::Migration[8.0]
  READER_COLUMNS = %i[region contact_person fax physical_address website].freeze

  def up
    create_table :adverts, if_not_exists: true do |t|
      t.string :title
      t.text :body
      t.text :categories
      t.string :image_file_name
      t.string :image_content_type
      t.integer :image_file_size
      t.datetime :image_updated_at
      t.date :expires_on
      t.integer :reader_id
      t.text :timber_species
      t.boolean :is_company_listing, default: false
      t.text :timber_for_sale
      t.text :supplier_of
      t.text :buyer_of
      t.text :services
      t.text :business_description
      t.text :admin_notes
      t.boolean :ffr_contact
      t.timestamps null: true
    end
    %i[categories timber_species].each { |column| change_column :adverts, column, :text }
    add_index :adverts, :reader_id, if_not_exists: true
    READER_COLUMNS.each { |column| add_column :readers, column, :string, if_not_exists: true }

    create_table :marketplace_lists, if_not_exists: true do |t|
      t.string :key, null: false, index: { unique: true }
      t.string :heading, null: false
      t.text :items
      t.timestamps
    end
    rename_choices
    RadiantMarketplace::Settings.store_defaults
  end

  # The readers' columns stay: they may have been there before.
  def down
    drop_table :marketplace_lists
    drop_table :adverts
  end

  private

  # Two Supplier of choices have new names. Adverts keep their dates.
  def rename_choices
    adverts = Class.new(ActiveRecord::Base) { self.table_name = "adverts" }
    adverts.reset_column_information
    RadiantMarketplace::ChoiceRenames::RENAMES.each_key do |column|
      adverts.where.not(column => nil).find_each do |advert|
        choices = RadiantMarketplace::Choices.load(advert[column])
        next unless RadiantMarketplace::ChoiceRenames.changes?(column, choices)

        advert.update_columns(column => RadiantMarketplace::Choices.dump(RadiantMarketplace::ChoiceRenames.apply(column, choices)))
      end
    end
  end
end

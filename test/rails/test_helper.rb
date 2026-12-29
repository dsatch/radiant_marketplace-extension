# Boots Radiant, from the radiant gem, with the reader and this extension
# loaded, on an empty database in a temporary folder.
require "tmpdir"
require "fileutils"
require "minitest"
ENV["RAILS_ENV"] = "test"
DATABASE_DIR = Dir.mktmpdir("radiant_marketplace_test")
# Not at_exit: that comes before the tests when Minitest is already loaded.
Minitest.after_run { FileUtils.remove_entry(DATABASE_DIR) }
# On MySQL instead, if TEST_DATABASE_URL names an empty database.
ENV["DATABASE_URL"] = ENV["TEST_DATABASE_URL"] || "sqlite3:#{DATABASE_DIR}/test.sqlite3"

radiant = Gem.loaded_specs.fetch("radiant").full_gem_path
require File.join(radiant, "config/environment")

# Radiant's tables, then the reader's, then this extension's.
ActiveRecord.maintain_test_schema = false
ActiveRecord::Schema.verbose = false
ActiveRecord::Migration.verbose = false
load File.join(radiant, "db/schema.rb")
schema_migrations = ActiveRecord::SchemaMigration.new(ActiveRecord::Base.connection_pool)
[RadiantReader::Engine, RadiantMarketplace::Engine].each do |engine|
  migrations = ActiveRecord::MigrationContext.new(engine.root.join("db/migrate").to_s)
  migrations.migrations.each { schema_migrations.delete_version(_1.version.to_s) }
  migrations.migrate
end

# Uploaded files go in the temporary folder too, not in the radiant gem's.
ActiveStorage::Blob.services = ActiveStorage::Service::Registry.new({ test: { service: "Disk", root: "#{DATABASE_DIR}/storage" } })
ActiveStorage::Blob.service = ActiveStorage::Blob.services.fetch(:test)

require "rails/test_help"

# Radiant keeps its settings in the cache, and a file in its own tmp folder
# to say when they change. Test runs at the same time would share both.
Rails.cache = ActiveSupport::Cache::MemoryStore.new
Radiant::Config.define_singleton_method(:cache_path) { DATABASE_DIR }
ActiveSupport::TestCase.setup { Radiant::Config.initialize_cache }

module MarketplaceFixtures
  Advert = RadiantMarketplace::Advert
  List = RadiantMarketplace::List
  Reader = RadiantReader::Reader
  FILES = "#{DATABASE_DIR}/files".freeze
  FileUtils.mkdir_p(FILES)

  def settings(values) = values.each { |key, value| Radiant::Config[key] = value }

  # The marketplace's group, set as the one whose members may advertise.
  def growers
    @growers ||= RadiantReader::Group.create!(name: "Timber Growers", public: true).tap do |group|
      settings("marketplace.member_group_ids" => group.id.to_s)
    end
  end

  def reader(name = "Ann", groups: [growers], **attributes)
    Reader.create!(name:, email: "#{name.parameterize}@example.nz", password: "password", password_confirmation: "password",
                   **attributes).tap do |made|
      made.update_columns(activated_at: Time.current)
      made.groups = groups
    end
  end

  def user(login, **roles)
    User.create!(name: login.capitalize, login:, email: "#{login}@example.org", password: "password",
                 password_confirmation: "password", **roles)
  end

  def advert(title = "Rimu slabs", by:, **attributes)
    Advert.create!(title:, body: "Kiln dried, two metres long", expires_on: 2.weeks.from_now, reader: by, **attributes)
  end

  def listing(by:, **attributes) = Advert.create!(is_company_listing: true, reader: by, **attributes)

  def picture_file(name = "slabs.jpg", width: 800, height: 400)
    path = "#{FILES}/#{name}"
    Vips::Image.black(width, height).new_from_image([200, 90, 0]).copy(interpretation: :srgb).cast(:uchar).write_to_file(path)
    path
  end

  def upload(path, type = "application/octet-stream") = Rack::Test::UploadedFile.new(path, type)
end
ActiveSupport::TestCase.include(MarketplaceFixtures)

# Errors raise in the tests, rather than giving an error page.
Rails.application.env_config["action_dispatch.show_exceptions"] = :rescuable

module MarketplaceRequests
  XHR = { "X-Requested-With" => "XMLHttpRequest" }.freeze

  def sign_in(reader)
    post "/account/reader_session", params: { reader_session: { email: reader.email, password: "password" } }
    assert_response :redirect
  end

  def sign_in_user(user) = post("/admin/login", params: { username_or_email: user.login, password: "password" })
end
ActionDispatch::IntegrationTest.include(MarketplaceRequests)

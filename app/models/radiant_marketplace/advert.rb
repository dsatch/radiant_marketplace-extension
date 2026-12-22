require "vips"

module RadiantMarketplace
  # A member's advert, or their company listing. The rules are in
  # AdvertRules, MemberGroups and AdvertSearch; this class finds and saves.
  class Advert < ActiveRecord::Base
    self.table_name = "adverts"

    CHOICES = %w[timber_species timber_for_sale buyer_of supplier_of services categories].freeze
    # The picture's sizes, as before, and what the server can make them of.
    SIZES = { "medium" => [640, 480], "thumb" => [120, 90] }.freeze
    PICTURES = %w[image/jpeg image/png image/gif image/webp].freeze
    PICTURE_BYTES = (1.kilobyte..5.megabytes)
    MAX_PIXELS = 100_000_000

    CHOICES.each { |column| serialize column, coder: Choices }

    belongs_to :reader, class_name: "RadiantReader::Reader", optional: true
    has_one_attached :picture

    attr_reader :upload

    validate :check_rules
    validate :check_upload, if: :upload
    validate :check_only_listing, on: :create

    scope :company_listings, -> { where(is_company_listing: true) }
    scope :not_company_listings, -> { where(is_company_listing: [false, nil]) }

    # What the public sees: adverts that haven't expired, and company
    # listings, whose owners are still marketplace members.
    scope :shown, lambda {
      where("adverts.expires_on > ? OR adverts.is_company_listing = ?", Date.current, true).where(reader_id: member_ids)
    }

    scope :found, lambda { |query: nil, sort: nil|
      options = AdvertSearch.find_options(query:, sort:)
      joins(:reader).where(options[:conditions]).order(Arel.sql(options[:order]), id: :desc)
    }

    # The readers in a marketplace group and, if the setting asks for it,
    # with a current subscription in the membership manager.
    def self.member_ids
      readers = RadiantReader::Membership.where(group_id: Settings.member_groups.ids).select(:reader_id)
      return readers unless needs_subscription?

      today = Date.current
      ::RadiantMembershipManager::Subscription.unscoped.where(reader_id: readers, cancelled_on: nil)
                                              .where(begins_on: ..today, expires_on: today..).select(:reader_id)
    end

    def self.needs_subscription? = Settings.subscriptions? && Settings.on?("marketplace.current_subscription?")

    def snippet = AdvertRules.snippet(body)
    def to_param = AdvertRules.to_param(id, title)
    def reader_postal_address = AdvertRules.postal_address(reader)
    def last_another_month = self.expires_on = AdvertRules.expires_on(today: Date.current)

    # The picture. Its name, type and size are also in the old columns.
    def image=(io)
      return if io.blank? || io.is_a?(String)

      @upload = io
      path = io.respond_to?(:tempfile) ? io.tempfile.path : io.path
      name = io.respond_to?(:original_filename) ? io.original_filename : File.basename(io.path)
      self.image_file_name = name.gsub(/[^A-Za-z0-9.\-_]+/, "_") # as Paperclip did
      self.image_content_type = Marcel::MimeType.for(Pathname.new(path), name:)
      self.image_file_size = File.size(path)
      self.image_updated_at = Time.current
      return if upload_problem

      self.picture = { io: File.open(path, "rb"), filename: image_file_name, content_type: image_content_type,
                       identify: false, metadata: { identified: true, analyzed: true } }
    end

    def blob_at(size)
      return unless picture.attached?
      return picture.blob if size == "original"

      box = SIZES[size] or return
      picture.blob.variant(resize_to_limit: box).processed.image.blob
    end

    # Its old address: /attachments/images/12/medium/slabs.jpg
    def picture_path(size) = ("/attachments/images/#{id}/#{size}/#{ERB::Util.url_encode(image_file_name)}" if picture.attached?)

    private

    def check_rules
      AdvertRules.errors(reader:, company_listing: is_company_listing?, expires_on:, title:, body:)
                 .each { |field, message| errors.add(field, message) }
    end

    # The old check for a second listing added this error too late to stop
    # the save.
    def check_only_listing
      return unless is_company_listing? && reader_id && self.class.company_listings.exists?(reader_id:)

      errors.add(:base, I18n.t("marketplace_extension.error.second_listing"))
    end

    def check_upload
      problem = upload_problem
      errors.add(:image, I18n.t("marketplace_extension.error.#{problem}")) if problem
    end

    def upload_problem
      return :picture_type unless PICTURES.include?(image_content_type)
      return :picture_size unless PICTURE_BYTES.cover?(image_file_size)

      :picture_unreadable unless readable?
    end

    # A small file can open into a huge picture.
    def readable?
      image = Vips::Image.new_from_file(upload.respond_to?(:tempfile) ? upload.tempfile.path : upload.path)
      image.width * image.height <= MAX_PIXELS
    rescue Vips::Error
      false
    end
  end
end

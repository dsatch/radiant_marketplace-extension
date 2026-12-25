module RadiantMarketplace
  # Browsing the marketplace, for anyone, and members' own adverts and
  # company listing.
  class AdvertsController < ApplicationController
    OWN = %i[new create edit update destroy renew my_adverts edit_company_listing].freeze

    skip_before_action :require_reader, only: :index_table
    before_action :require_membership, only: OWN
    before_action :load_advert, only: %i[edit update destroy renew]

    def index
      @adverts = page_of_adverts
      render_page
    end

    # Only the list, for a search or another page of it.
    def index_table
      @adverts = page_of_adverts
      render partial: "table", formats: [:html], layout: false
    end

    def show
      @advert = Advert.shown.find_by(id: params[:id].to_i)
      if @advert
        @other_listings = Advert.shown.not_company_listings.where(reader_id: @advert.reader_id).order(:id)
        render_page
      else
        flash[:error] = t("marketplace_extension.not_found")
        redirect_to adverts_path
      end
    end

    def my_adverts
      @adverts = current_reader.adverts.not_company_listings.order(:id)
      render_page
    end

    def new
      @advert = Advert.new
      render_page
    end

    def edit = render_form

    def edit_company_listing
      @advert = current_reader.adverts.company_listings.first || new_listing
      render_page
    end

    def create
      return save_listing(new_listing) if written[:is_company_listing] == "1"

      @advert = Advert.new(reader: current_reader, **advert_fields)
      @advert.last_another_month
      return render_form(:new) unless @advert.save

      flash[:notice] = t("marketplace_extension.created")
      redirect_to my_adverts_adverts_path, status: :see_other
    end

    def update
      return save_listing(@advert) if @advert.is_company_listing?
      return render_form(:edit) unless @advert.update(advert_fields)

      flash[:notice] = t("marketplace_extension.updated")
      redirect_to my_adverts_adverts_path, status: :see_other
    end

    def renew
      @advert.last_another_month
      @advert.save!(validate: false)
      flash[:notice] = AdvertRules.renewed_message(l(@advert.expires_on, format: :default))
      redirect_to my_adverts_adverts_path, status: :see_other
    end

    def destroy
      @advert.destroy
      flash[:notice] = t("marketplace_extension.deleted")
      redirect_to my_adverts_adverts_path, status: :see_other
    end

    private

    def load_advert = @advert = current_reader.adverts.find(params[:id].to_i)
    def new_listing = Advert.new(is_company_listing: true, reader: current_reader)

    def page_of_adverts
      page = AdvertSearch.pagination(page: scalar_param(:page)&.to_i&.clamp(1, 1_000_000))
      Advert.shown.includes(:reader).with_attached_picture.found(query: scalar_param(:query)&.first(200), sort: scalar_param(:sort))
            .paginate(**page)
    end

    def written
      @written ||= params.fetch(:advert, {}).permit(:title, :body, :image, :business_description, :is_company_listing,
                                                    **Advert::CHOICES.to_h { [_1.to_sym, []] },
                                                    reader_attributes: ReaderAdverts::MEMBER_FIELDS)
    end

    def advert_fields = written.slice(:title, :body, :image).to_h.symbolize_keys.merge(choices(%w[categories]))

    # Only what's in the site's lists, from the lists that were sent.
    def choices(columns)
      columns.select { written.key?(_1) }.to_h { |column| [column.to_sym, lists[column].keep(written[column])] }
    end

    # A company listing's contact details are the reader's own.
    def save_listing(listing)
      @advert = listing
      reader = listing.reader = current_reader
      listing.assign_attributes(written.slice(:business_description).to_h.merge(choices(Advert::CHOICES - %w[categories])))
      reader.assign_attributes(written[:reader_attributes] || {})
      saved = Advert.transaction { (reader.save && listing.save) || raise(ActiveRecord::Rollback) }
      unless saved
        reader.errors.full_messages.each { listing.errors.add(:base, _1) }
        return render :edit_company_listing, status: :unprocessable_entity
      end

      flash[:notice] = t("marketplace_extension.listing_saved")
      redirect_to Settings.path("marketplace.members_path") || my_adverts_adverts_path, status: :see_other
    end

    def render_form(template = nil)
      template ||= @advert.is_company_listing? ? :edit_company_listing : :edit
      @advert.errors.any? ? render(template, status: :unprocessable_entity) : render_page(template)
    end
  end
end

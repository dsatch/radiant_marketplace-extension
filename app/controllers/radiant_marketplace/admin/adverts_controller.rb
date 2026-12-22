module RadiantMarketplace
  module Admin
    # Every advert and company listing, for administrators and designers.
    class AdvertsController < ::Admin::ResourceController
      model_class Advert
      include Rails.application.routes.url_helpers
      helper RadiantMarketplace::AdvertsHelper
      helper_method :lists, :may_change_email?
      protect_from_forgery with: :exception, prepend: true
      require_role :admin, :designer, denied_url: { controller: "/admin/pages", action: "index" },
                                      denied_message: "You must be an administrator or designer to manage the marketplace."

      def show = @advert = Advert.find(params[:id].to_i)

      def create
        @advert.assign_attributes(advert_fields)
        save_or(:new) { response_for :create }
      end

      def update
        same_reader = @advert.reader_id == written[:reader_id].to_i
        @advert.assign_attributes(advert_fields)
        # The contact details shown were the reader's it had.
        @advert.reader.assign_attributes(reader_fields) if @advert.reader && same_reader
        save_or(:edit) { response_for :update }
      end

      private

      def model_name = "Advert"
      def lists = @lists ||= List.all_lists
      def load_models = self.models = Advert.includes(:reader).order(:id).to_a
      def load_model = self.model = params[:id] ? Advert.find(params[:id].to_i) : Advert.new
      def index_page_for_model = { action: "index" }

      # A reader's email address is how they sign in, and an administrator's
      # reader shares theirs, so only administrators change it.
      def may_change_email? = current_user.admin?

      def written
        @written ||= params.require(:advert).permit(:reader_id, :is_company_listing, :expires_on, :title, :body, :image,
                                                    :business_description, **Advert::CHOICES.to_h { [_1.to_sym, []] },
                                                    reader_attributes: ReaderAdverts::FIELDS)
      end

      def advert_fields
        chosen = Advert::CHOICES.select { written.key?(_1) }.to_h { |column| [column, lists[column].keep(written[column])] }
        written.except(:reader_attributes, *Advert::CHOICES).to_h.merge(chosen)
      end

      def reader_fields
        fields = written[:reader_attributes] || {}
        may_change_email? ? fields : fields.except(:email)
      end

      def save_or(form)
        reader = @advert.reader
        saved = Advert.transaction do
          ((!reader&.changed? || reader.save) && @advert.save) || raise(ActiveRecord::Rollback)
        end
        return yield if saved

        reader&.errors&.full_messages&.each { @advert.errors.add(:base, _1) }
        flash.now[:error] = t("marketplace_extension.not_saved")
        render form, status: :unprocessable_entity
      end
    end
  end
end

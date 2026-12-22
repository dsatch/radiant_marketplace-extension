module RadiantMarketplace
  module Admin
    # The lists that members choose from: each one's heading and items.
    class ListsController < ::Admin::ResourceController
      model_class List
      include Rails.application.routes.url_helpers
      protect_from_forgery with: :exception, prepend: true
      require_role :admin, denied_url: { controller: "/admin/pages", action: "index" },
                           denied_message: "You must be an administrator to change the marketplace's lists."

      def update
        if @list.update(params.require(:list).permit(:heading, :items))
          response_for :update
        else
          flash.now[:error] = @list.errors.full_messages.to_sentence
          render :edit, status: :unprocessable_entity
        end
      end

      private

      def model_name = "List"
      def load_models = self.models = OptionLists::KEYS.map { List.for(_1) }
      def load_model = self.model = List.for(params[:id])
      def index_page_for_model = { action: "index" }
      def edit_model_path = edit_admin_marketplace_list_path(params[:id])
    end
  end
end

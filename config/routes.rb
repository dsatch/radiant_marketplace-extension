# The marketplace's pages, at the old addresses.
RadiantMarketplace::Engine.routes.draw do
  resources :adverts do
    collection do
      get :edit_company_listing
      get :index_table
      get :my_adverts
    end
    put :renew, on: :member
  end
  get "attachments/images/:id/:size/:filename", to: "pictures#show", format: false, constraints: { id: /\d+/, filename: %r{[^/]+} }
end

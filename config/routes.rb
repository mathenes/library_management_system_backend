Rails.application.routes.draw do
  # Set up Devise mapping at the top level
  devise_for :users,
    skip: :all,
    controllers: {
      sessions: "api/v1/sessions",
      registrations: "api/v1/registrations"
    }

  namespace :api do
    namespace :v1 do
      # Define only the routes we actually use with proper Devise mapping
      devise_scope :user do
        post   "sign_in",  to: "sessions#create",      as: :user_session
        delete "sign_out", to: "sessions#destroy",     as: :destroy_user_session
        post   "sign_up",  to: "registrations#create", as: :user_registration
      end

      get "profile", to: "profile#show"

      resources :books, only: [ :index, :create, :update, :destroy ]
      resources :borrowings, only: [ :create ] do
        resource :return, only: [ :update ]
      end
      resources :search, only: [ :index ]

      namespace :librarian do
        resources :dashboard, only: [ :index ]
      end
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
end

Rails.application.routes.draw do
  root "pages#splash"

  # PWA : manifest + service worker (installation, cache, hors ligne)
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "up" => "rails/health#show", as: :rails_health_check

  # EF1 : compte et connexion
  get    "connexion"   => "sessions#new",      as: :login
  post   "connexion"   => "sessions#create"
  delete "deconnexion" => "sessions#destroy",  as: :logout
  get    "inscription" => "registrations#new", as: :signup
  post   "inscription" => "registrations#create"
  resources :passwords, param: :token, only: %i[new create edit update]
  resource :lock, only: %i[show update]

  get "accueil" => "dashboard#show", as: :dashboard
  resources :operations
  resources :categories, except: :show
  resources :budgets, except: :show
  resources :savings_goals, path: "epargne", except: :show do
    member { patch :contribute }
  end
  resources :recurring_operations, path: "recurrentes", except: :show
  resources :wallets, path: "portefeuilles", except: :show
  resources :transfers, only: %i[create destroy]
  get "statistiques" => "stats#show", as: :stats
  resources :notifications, only: :index
  get "export"          => "exports#new",       as: :export
  get "export/csv"      => "exports#csv",       as: :export_csv
  get "export/imprimer" => "exports#printable", as: :export_print

  resource :profile, path: "profil", only: %i[show edit update] do
    patch :password
    patch :pin
    delete :pin, action: :remove_pin, as: :remove_pin
  end

  namespace :admin do
    root "users#index"
    resources :users, only: :index do
      member do
        patch :toggle_block
        post :reset_link
      end
    end
    resources :categories, except: :show
  end
end

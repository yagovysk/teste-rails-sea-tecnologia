Rails.application.routes.draw do
  devise_for :users, controllers: { sessions: "users/sessions", registrations: "users/registrations" }

  devise_scope :user do
    get "customer/sign_in", to: "users/sessions#new_customer", as: :customer_sign_in
    get "agent/sign_in", to: "users/sessions#new_agent", as: :agent_sign_in
    get "admin/sign_in", to: "users/sessions#new_agent", as: :admin_sign_in
    post "customer/sign_in", to: "users/sessions#create_customer"
    post "agent/sign_in", to: "users/sessions#create_agent"
    post "admin/sign_in", to: "users/sessions#create_agent"
  end

  if Rails.env.development?
    mount LetterOpenerWeb::Engine, at: "/letter_opener"
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  namespace :admin do
    get "dashboard", to: "dashboard#index", as: :dashboard
    resources :users, controller: "/users"
    resources :customers
  end

  namespace :customer do
    resources :tickets, only: %i[index show new create edit update] do
      member do
        patch :close
      end

      resources :comments, only: %i[create]
    end
  end

  namespace :agent do
    resources :tickets, only: %i[index show] do
      member do
        patch :assign
        patch :change_status, path: "status"
      end

      resources :comments, only: %i[create]
    end
  end

  authenticated :user do
    root "home#index", as: :authenticated_root
  end

  unauthenticated do
    root "landing#index", as: :unauthenticated_root
  end

  resources :tickets do
    member do
      patch :assign
      patch :change_status, path: "status"
      patch :close
    end

    resources :comments
  end
end

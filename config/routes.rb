Rails.application.routes.draw do
  root "daily_menus#index"

  resources :users, only: %i[new create]
  resource :session, only: %i[new create destroy]
  resources :daily_menus, only: %i[index show]
  resource :mypage, only: %i[show]
  resources :orders, only: %i[show new create edit update] do
    resource :cancellation, only: %i[create], module: :orders
    resource :review, only: %i[new create], module: :orders
  end
  resources :subscriptions, only: %i[index new create edit update]

  namespace :admin do
    root "delivery_lists#show"

    resource :session, only: %i[new create destroy]
    resource :delivery_list, only: %i[show]
    resources :orders, only: %i[index show update]
    resources :daily_menus, only: %i[index new create edit update destroy]
    resource :subscription_generation, only: %i[new create]
    resources :bentos, only: %i[index new create edit update destroy]
    resources :delivery_areas, only: %i[index new create edit update destroy]
    resources :users, only: %i[index show]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end

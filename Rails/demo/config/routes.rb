Rails.application.routes.draw do
  # Answers 200 if the application boots without exceptions, for monitoring
  get "up" => "rails/health#show", as: :rails_health_check

  resources :notes, only: :create
  root "notes#index"
end

Rails.application.routes.draw do
  # API versioning (like Laravel's api.php with prefix)
  namespace :api do
    namespace :v1 do
      # Authentication routes
      post "auth/signup", to: "authentication#signup"
      post "auth/login", to: "authentication#login"
      get "auth/me", to: "authentication#me"

      # Admin routes (RBAC - requires admin role)
      namespace :admin do
        resources :users, only: [ :index, :show, :update, :destroy ]
      end

      # RESTful routes (like Laravel's Route::apiResource)
      resources :posts do
        # Nested routes for comments (like Laravel's nested resources)
        resources :comments, only: [ :index, :create, :update, :destroy ]
      end
    end
  end

  # Health check endpoint
  get "up" => "rails/health#show", as: :rails_health_check
end

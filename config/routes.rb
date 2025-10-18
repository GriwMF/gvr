Rails.application.routes.draw do
  if Rails.env.development?
    mount GraphiQL::Rails::Engine, at: "/graphiql", graphql_path: "/graphql"
  end
  post "/graphql", to: "graphql#execute"
  
  # REST API routes
  namespace :api do
    namespace :v1 do
      # Users routes
      resources :users, only: [:index, :show, :create, :update, :destroy] do
        member do
          get :posts
          get :comments
          get :published_posts
          get :recent_posts
          get :with_posts_and_comments
        end
      end
      
      # Posts routes
      resources :posts, only: [:index, :show, :create, :update, :destroy] do
        member do
          get :comments
        end
        collection do
          get :popular
          get :recent
        end
      end
      
      # Comments routes
      resources :comments, only: [:index, :show, :create, :update, :destroy]
    end
  end
  
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end

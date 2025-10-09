Rails.application.routes.draw do
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # API routes
  namespace :api do
    namespace :v1 do
      # Test endpoint
      get 'test', to: 'test#index'
      devise_for :users, controllers: {
        sessions: 'api/v1/sessions',
        registrations: 'api/v1/registrations',
        passwords: 'api/v1/passwords'
      }, skip: [:confirmations]
      
                        resources :activities do
                    collection do
                      get :current
                      patch :stop_current
                      get :titles
                      get :all_activities
                      put :update_by_title
                    end
                  end
                  
                  # Публичные маршруты для шаринга
                  resources :users, only: [] do
                    member do
                      get :public
                    end
                    resources :activities, only: [], controller: 'user_activities' do
                      member do
                        get :public
                      end
                    end
                  end
    end
  end

  # Defines the root path route ("/")
  # root "posts#index"
end

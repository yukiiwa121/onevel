Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"

  namespace :api do
    namespace :v1 do
       get "csrf", to: "csrf#show"
       post "register", to: "registrations#create"
        # 共通認証
        post "login", to: "sessions#create"
        get "me", to: "sessions#show"
        delete "logout", to: "sessions#destroy"

       # マスターデータ取得
       resources :prefectures, only: [ :index ]
       resources :experiences, only: [ :index ]
       resources :dog_breeds, only: [ :index ]
       resources :spot_categories, only: [ :index ]

        # 一般閲覧者向け
        resources :hotels, only: [ :index, :show ]

        # 一般会員専用
        resources :dog_profiles, only: [ :index, :show, :create, :update, :destroy ] do
          member do
            get :photo
          end
        end

        # 管理者専用
        namespace :admin do
        get "dashboard", to: "dashboard#show"
        resources :hotels, only: [ :index, :show, :create, :update, :destroy ]
        resources :spots, only: [ :index, :show, :create, :update, :destroy ]
      end
    end
  end
end

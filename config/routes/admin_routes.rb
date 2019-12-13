module AdminRoutes
  def self.extended(router)
    router.instance_exec do
      get '/admin', to: 'admin#index', as: :admin

      namespace :admin do
        resources :users, :admins
      end
    end
  end
end
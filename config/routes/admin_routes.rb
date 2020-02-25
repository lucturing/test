module AdminRoutes
  def self.extended(router)
    router.instance_exec do
      get '/admin', to: 'admin#index', as: :admin
      namespace :admin do
        get '/mail-preview', to: 'mail#preview'

        %i(
          admins
          accounts
          decryption_logs
          invitations
          users
        ).map do |resource|
          resources resource
        end
      end
    end
  end
end
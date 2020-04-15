module AdminRoutes
  def self.extended(router)
    router.instance_exec do
      get '/admin', to: 'admin#index', as: :admin
      namespace :admin do
        get '/mail-preview', to: 'mail#preview'
        get '/pdf-preview', to: 'pdf#preview'
        %i(
          admins
          accounts
          decryption_logs
          invitations
          mail
          quotes
          users
        ).map do |resource|
          resources resource
        end
      end
    end
  end
end
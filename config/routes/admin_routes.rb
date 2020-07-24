module AdminRoutes
  def self.extended(router)
    router.instance_exec do
      get '/admin', to: 'admin#index', as: :admin
      namespace :admin do
        get '/mail-preview', to: 'mail#preview'
        get '/pdf-preview', to: 'pdf#preview'
        %i[
          admins
          accounts
          conversations
          counterparties
          decryption_logs
          invitations
          mail
          recurring_transfers
          quotes
          users
        ].map { |resource| resources resource }
      end
    end
  end
end

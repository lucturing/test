module AdminRoutes
  def self.extended(router)
    router.instance_exec do
      get '/admin', to: 'admin#index', as: :admin
      get '/admin/unilinks', to: 'admin#unilinks', as: :unilinks
      namespace :admin do
        get '/mail-preview', to: 'mail#preview'
        get '/pdf-preview', to: 'pdf#preview'
        get '/tp_statement', to: 'pdf#tp_statement'
        get '/account-statement-preview', to: 'pdf#account_statement'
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

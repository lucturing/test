module ApiRoutes
  def self.extended(router)
    router.instance_exec do
      post '/graphql', to: 'graphql#execute'
      post '/webhooks/plaid', to: 'webhooks#plaid'
      post '/webhooks/link', to: 'webhooks#plaid'
      post '/webhooks/tp', to: 'webhooks#tp'
      post '/webhooks/mandrill', to: 'webhooks#mandrill'
      post '/webhooks/mailgun', to: 'webhooks#mailgun'
      post '/webhooks/alloy', to: 'webhooks#alloy'
      post '/webhooks/sam', to: 'webhooks#sam'
      post '/webhooks/april', to: 'webhooks#april'
      post '/webhooks/astra', to: 'webhooks#astra'

      # IVR
      namespace :hal do
        get '/first_name', to: 'users#first_name'
        get '/send_app_link', to: 'users#send_app_link'
        get '/birthdate_auth', to: 'users#birthdate_auth'
        get '/validate_ssn', to: 'users#validate_ssn'
        get '/balances/show', to: 'balances#current_balance'
        get '/has_miser_account', to: 'users#has_miser_account'
        get '/team_name', to: 'users#team_name'
        get '/freeze_card', to: 'cards#freeze'
        get '/voicemail_received', to: 'users#voicemail_received'
        post '/voicemail_received', to: 'users#voicemail_received'
      end

      namespace :api do
        resources :accounts, only: %i[index show]
        resources :transactions, only: %i[index]
        resource :account_webhook_enrollments, only: %i[create destroy]
        get '/in_app_provisioning/apple', to: 'in_app_provisioning#apple'
        post '/in_app_provisioning/apple', to: 'in_app_provisioning#apple'
        post '/pusher/auth', to: 'pusher#auth'
        post '/data_ingest/log', to: 'data_ingest#log'
        get '/astra/transfers/:id', to: 'astra#transfer'
        get '/astra/customers/:id', to: 'astra#customer'
      end

      mount ActionCable.server, at: '/cable'
    end
  end
end

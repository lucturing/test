module ApiRoutes
  def self.extended(router)
    router.instance_exec do
      post '/graphql', to: 'graphql#execute'
      post '/webhooks/plaid', to: 'webhooks#plaid'
      post '/webhooks/tp', to: 'webhooks#tp'
      post '/webhooks/mandrill', to: 'webhooks#mandrill'
      post '/webhooks/mailgun', to: 'webhooks#mailgun'

      # IVR
      namespace :hal do
        get '/first_name', to: 'users#first_name'
      end

      mount ActionCable.server, at: '/cable'
    end
  end
end

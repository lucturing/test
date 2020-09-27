module ApiRoutes
  def self.extended(router)
    router.instance_exec do
      post '/graphql', to: 'graphql#execute'
      post '/webhooks/plaid', to: 'webhooks#plaid'
      post '/webhooks/tp', to: 'webhooks#tp'
      post '/webhooks/mandrill', to: 'webhooks#mandrill'
      post '/webhooks/sendgrid-cx', to: 'webhooks#sendgrid_cx'
      mount ActionCable.server, at: '/cable'
    end
  end
end

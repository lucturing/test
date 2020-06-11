module ApiRoutes
  def self.extended(router)
    router.instance_exec do
      post '/graphql', to: 'graphql#execute'
      post '/webhooks/plaid', to: 'webhooks#plaid'
      mount ActionCable.server, at: '/cable'
    end
  end
end

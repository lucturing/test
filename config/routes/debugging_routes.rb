module DebuggingRoutes
  def self.extended(router)
    router.instance_exec do
      if ENV.fetch('SERVER_ENV', 'production') == 'development'
        require 'sidekiq/web'
        mount Sidekiq::Web => '/sidekiq'
        mount GraphiQL::Rails::Engine, at: "/graphiql", graphql_path: "/graphql"
      end
    end
  end
end

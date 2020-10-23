module DebuggingRoutes
  def self.extended(router)
    router.instance_exec do
      require 'sidekiq/web'
      if ENV.fetch('SERVER_ENV', 'production') == 'production'
        Sidekiq::Web.use Rack::Auth::Basic do |username, password|
          # Protect against timing attacks:
          # - See https://codahale.com/a-lesson-in-timing-attacks/
          # - See https://thisdata.com/blog/timing-attacks-against-string-comparison/
          # - Use & (do not use &&) so that it doesn't short circuit.
          # - Use digests to stop length information leaking (see also ActiveSupport::SecurityUtils.variable_size_secure_compare)
          ActiveSupport::SecurityUtils.secure_compare(
            ::Digest::SHA256.hexdigest(username),
            ::Digest::SHA256.hexdigest(ENV['SIDEKIQ_USERNAME'])
          ) &
            ActiveSupport::SecurityUtils.secure_compare(
              ::Digest::SHA256.hexdigest(password),
              ::Digest::SHA256.hexdigest(ENV['SIDEKIQ_PASSWORD'])
            )
        end
      end
      if ENV.fetch('SERVER_ENV', 'production').in?(%w[development preprod])
        mount GraphiQL::Rails::Engine, at: '/graphiql', graphql_path: '/graphql'
      end
      mount Sidekiq::Web, at: '/sidekiq'
    end
  end
end

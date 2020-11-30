redis_resource_url = ENV.fetch('REDIS_URL', 'redis://localhost:6379')
redis_resource_url += '/1' if Rails.env.test?
Sidekiq.configure_server { |config| config.redis = { url: redis_resource_url } }

Sidekiq.configure_client { |config| config.redis = { url: redis_resource_url } }

redis_resource_url = ENV.fetch('REDIS_URL', 'redis://localhost:6379')
redis_resource_url += '/1' if Rails.env.test?
Sidekiq.configure_server do |config|
  config.redis = {
    url: redis_resource_url,
    ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE }
  }
end

Sidekiq.configure_client do |config|
  config.redis = {
    url: redis_resource_url,
    ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE }
  }
end

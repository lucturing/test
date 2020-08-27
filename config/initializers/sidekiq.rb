unless Rails.env.development? || Rails.env.test?
  redis_resource_url = ENV.fetch('REDIS_URL')
  redis_resource_url += '/1' if Rails.env.test?

  Sidekiq.configure_server do |config|
    config.redis = { url: redis_resource_url }
  end

  Sidekiq.configure_client do |config|
    config.redis = { url: redis_resource_url }
  end
end

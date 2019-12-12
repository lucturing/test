Raven.configure do |config|
  config.dsn = ENV['SENTRY_DSN']
  config.excluded_exceptions += [
    'ActionController::InvalidCrossOriginRequest',
    'SafeJobRetryError',
    'SignalException',
    'Sidekiq::Shutdown'
  ]
  config.current_environment = ENV.fetch('SERVER_ENV', 'production')
  config.sanitize_fields = Rails.application.config.filter_parameters.map(&:to_s)
end

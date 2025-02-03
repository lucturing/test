Sentry.init do |config|
  config.dsn = ENV['SENTRY_DSN']
  config.breadcrumbs_logger = %i[active_support_logger http_logger]
  config.traces_sample_rate = 0.1
  config.profiles_sample_rate = 0.1

  config.excluded_exceptions +=
    %w[
      ActionController::InvalidCrossOriginRequest
      SafeJobRetryError
      SignalException
      Sidekiq::Shutdown
    ]
  config.sanitize_fields = Rails.application.config.filter_parameters.map(&:to_s)
end

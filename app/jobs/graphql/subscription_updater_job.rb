module Graphql
  class SubscriptionUpdaterJob < ActiveJob::Base
    sidekiq_options retry: false
    queue_as :high

    def perform(subscription_name:, scope:, args: {}, object: nil)
      Rails
        .logger
        .tagged('Anna Debug') do
          Rails
            .logger.info "SubscriptionUpdaterJob — subscription_name: #{subscription_name}, args: #{args}, object: #{object}, scope: #{scope}"
        end
      begin
        WasabiSchema.subscriptions.trigger(
          subscription_name,
          args,
          object,
          scope: scope
        )
      rescue StandardError => e
        Rails
          .logger
          .tagged('Anna Debug') do
            Rails
              .logger.info "SubscriptionUpdaterJob encountered an error: #{e}"
          end
      end
      Rails
        .logger
        .tagged('Anna Debug') do
          Rails.logger.info 'SubscriptionUpdaterJob is complete'
        end
    end
  end
end

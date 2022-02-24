module Graphql
  class SubscriptionUpdaterJob < ActiveJob::Base
    sidekiq_options retry: false
    queue_as :urgent

    def perform(subscription_name:, scope:, args: {}, object: nil)
      WasabiSchema.subscriptions.trigger(
        subscription_name,
        args,
        object,
        scope: scope
      )
    end
  end
end

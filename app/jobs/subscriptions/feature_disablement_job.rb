module Subscriptions
  class FeatureDisablementJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        subscription = Subscription.find(id)
        unless subscription.subscriber.active_subscriptions.exists?
          Subscriptions::ZetaPlusFeatureManager.new(
            subscription:
          ).disable
        end
        subscription.update(deactivated_features_at: Time.current)
      else
        Subscription
          .where(deactivate_features_on: Date.today)
          .pluck(:id)
          .map { |id| FeatureDisablementJob.perform_later(id:) }
      end
    end
  end
end

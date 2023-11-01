module Subscriptions
  class FeatureDisablementJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        Subscriptions::ZetaPlusFeatureManager.new(
          subscription: Subscription.find(id)
        ).disable
      else
        Subscription
          .where(deactivate_features_on: Date.today)
          .pluck(:id)
          .map { |id| FeatureDisablementJob.perform_later(id: id) }
      end
    end
  end
end

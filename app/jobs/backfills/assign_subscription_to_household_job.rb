module Backfills
  class AssignSubscriptionToHouseholdJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        subscription = Subscription.find(id)
        joins = SubscriptionTeam.where(subscription_id: subscription.id)
        if joins.one?
          subscription.update(subscriber: joins.first.team.household)
        else
          raise Exception.new(
                  "Subscription #{subscription.id} has #{joins.count} team joins"
                )
        end
      else
        Subscription
          .where(subscriber_id: nil)
          .pluck(:id)
          .map { |id| AssignSubscriptionToHouseholdJob.perform_later(id: id) }
      end
    end
  end
end

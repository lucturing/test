module Mailers
  class SubscriptionTrialEndingJob < ActiveJob::Base
    queue_as :low

    def perform(subscription_id: nil)
      if subscription_id
        subscription = Subscription.find(subscription_id)
        subscription
          .billing_account
          .owners
          .each do |owner|
            ZetaPlusMailer.trial_end_reminder(
              user: owner,
              subscription: subscription
            ).deliver
          end
      else
        # enqueue this job for each subscription
        Subscription.reminder_needed.find_each do |subscription|
          Mailers::SubscriptionTrialEndingJob.perform_later(
            subscription_id: subscription.id
          )
        end
      end
    end
  end
end

ADMIN = Admin.find_by(email: 'anna@askzeta.com')
subscription_ids = [227, 228, 233, 238, 239, 242, 244, 246]

results = nil
begin
  results =
    CSV.generate do |csv|
      csv << %w[subscription_id household_id billing_account_id status]

      subscription_ids.each do |subscription_id|
        subscription = Subscription.find(subscription_id)

        Subscriptions::Canceler.new(
          subscription: subscription,
          canceler: ADMIN,
          code: Subscription::DUNNING_CANCEL_CODE
        ).process

        Features::Disablers::AutomationPlus.new(
          owner: subscription.subscriber.teams.first
        ).process

        subscription.reload.notify_subscribers

        csv << [
          subscription_id,
          subscription.subscriber_id,
          subscription.billing_account_id,
          subscription.status
        ]
      end
    end
end

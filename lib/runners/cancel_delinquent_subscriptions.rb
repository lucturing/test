ADMIN = Admin.find_by(email: 'anna@askzeta.com')
subscription_ids = [139, 144, 151, 155, 156, 159, 160]

results = nil
begin
  results =
    CSV.generate do |csv|
      csv << %w[subscription_id household_id billing_account_id status]

      subscription_ids.each do |subscription_id|
        subscription = Subscription.find(subscription_id)
        Subscriptions::Canceler.new(subscription: subscription, canceler: ADMIN)
          .process

        Features::Disablers::AutomationPlus.new(
          owner: subscription.subscriber.teams.first
        ).process

        csv << [
          subscription_id,
          subscription.subscriber_id,
          subscription.billing_account_id,
          subscription.reload.status
        ]
      end
    end
end

# Turn off SAM
Users::ShutdownSendJob.perform_later

AccountApplication.not_archived.manual_review.where(created_at: ..90.days.ago.beginning_of_day).update_all(
  updated_at: Time.current,
  status: Treasury::Utils::REJECTED_STATUS,
  final_decisioned_at: Time.current,
  skip_notifications: true
)

AccountApplication.not_archived.manual_review.where(created_at: 90.days.ago.beginning_of_day..Time.current).map do |aa|
  aa.update(
    status: Treasury::Utils::REJECTED_STATUS,
    final_decisioned_at: Time.current
  )

  aa.users.map do |user|
    next unless user.is_a?(User)

    event_already_exists =
      ActivityEvent
      .where(event: Activity::Accounts::Denied::EVENT, user:)
      .select { |ae| ae.meta['id'] == aa.id }
      .present?

    next if event_already_exists

    ActivityEvent.create(
      event: Activity::Accounts::Denied::EVENT,
      user:,
      meta: {
        id: aa.id
      }
    )
  end
end

# after 5p ET on 4/9/2025
# Trigger interest calc for april 1-9
Accounts::InterestCalculatorJob.perform_later(month: 4, year: 2025)
# on 4/10/2025
Accounts::InterestProcessorJob.perform_later(month: 4, year: 2025)
# then wait for payout to complete.
# update all april and may 2025 interest rates to 0%
MonthlyAccountSnapshot.where(month: [4, 5], year: 2025, is_vip: true).update_all(
  interest_rate: 0, updated_at: Time.current
)

# after interest payout
Accounts::SunsetClosureJob.perform_later

Subscription.active.map do |subscription|
  canceler = Subscriptions::Canceler.new(
    subscription:, canceler: Admin.kevin
  )
  canceler.process(skip_feature_disablement: true)
end

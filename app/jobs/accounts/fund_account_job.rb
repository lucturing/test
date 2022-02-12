module Accounts
  class FundAccountJob < ActiveJob::Base
    queue_as :low

    def perform
      send_alerts(days_since_open: 2)
      send_alerts(days_since_open: 5)
      send_alerts(days_since_open: 12)
      send_alerts(days_since_open: 15)
      send_alerts(days_since_open: 22)
      send_alerts(days_since_open: 30)
      send_alerts(days_since_open: 45)
      send_alerts(days_since_open: 60)
    end

    def send_alerts(days_since_open:)
      Account
        .not_demo
        .where(
          created_at:
            days_since_open.days.ago.beginning_of_day..days_since_open.days.ago
              .end_of_day,
          initially_funded_at: nil
        )
        .map do |account|
          next if Transfer.where(creator_id: account.user_ids).exists?
          account.users.map do |user|
            ActivityEvent.create(
              event: Activity::Accounts::AccountNotYetFunded::EVENT,
              user: user,
              meta: {
                id: account.id,
                days_since_open: days_since_open
              }
            )
          end
        end
    end
  end
end

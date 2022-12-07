module Accounts
  class FundAccountJob < ActiveJob::Base
    queue_as :low

    def perform
      send_alerts(days_since_open: 1)
      send_alerts(days_since_open: 2)
      send_alerts(days_since_open: 5)
      send_alerts(days_since_open: 7)
      send_alerts(days_since_open: 10)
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
        .not_closed
        .not_pending_closure
        .where(
          created_at:
            days_since_open.days.ago.beginning_of_day..days_since_open.days.ago
              .end_of_day
        )
        .map do |account|
          if account.attempted_funding? && days_since_open == 1
            account.users.map do |user|
              next if account.account_type == 'individual'
              Mailchimp::Journeys.new(
                user: user,
                journey_name: 'welcome_pt_2_funded'
              ).process
            end
          else
            if account.attempted_funding? ||
                 account.account_type == 'individual'
              next
            end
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
end

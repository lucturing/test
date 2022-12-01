module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(user_id: nil)
      if user_id
        user = User.find_by(id: user_id)
        return unless user
        ActivityEvent.create(
          event: Activity::Accounts::BalanceUpdate::EVENT,
          user: user,
          meta: {
            async: true
          }
        )
      else
        User
          .joins(team_memberships: { team: :accounts })
          .where(
            team_memberships: {
              push_balance_updates: true
            },
            accounts: {
              closed_at: nil
            }
          )
          .distinct(:id)
          .find_each do |user|
            BalanceNotificationJob
              .set(
                wait_until:
                  DateTime.parse(
                    "#{Date.current} 8:30:00 #{
                      user.formatted_timezone || 'Pacific Time (US & Canada)'
                    }"
                  )
              )
              .perform_later(user_id: user.id)
          end
      end
    end
  end
end

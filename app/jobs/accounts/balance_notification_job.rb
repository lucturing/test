module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil, user_id: nil)
      if account_id && user_id
        user = User.find(user_id)
        account = user.accounts.find_by(id: account_id)
        if account && user
          BalanceNotifier.new(account: account, user: user).process
        end
      else
        Account.not_pending_closure.find_each do |a|
          a
            .users
            .where(push_balance_updates: true)
            .map do |user|
              BalanceNotificationJob
                .set(
                  wait_until:
                    DateTime.parse(
                      "#{Date.current} 8:00:00 #{
                        user.formatted_timezone || 'Pacific Time (US & Canada)'
                      }"
                    )
                )
                .perform_later(account_id: a.id, user_id: user.id)
            end
        end
      end
    end
  end
end

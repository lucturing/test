module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        return false unless account && account.funded?

        bp =
          Accounts::BalancePresenter.new(account: account, force_realtime: true)
            .present
        event =
          if bp.total_balance <= 0
            'low_balance_update'
          elsif bp.bill_reserve_balance < bp.bill_reserve_target_balance
            'low_bill_reserve_update'
          else
            'balance_update'
          end
        account.users.where(push_balance_updates: true).map do |user|
          if event == 'low_bill_reserve_update'
            notified_yesterday =
              ActivityEvent.where(
                event: event,
                user: user,
                created_at: 1.day.ago.beginning_of_day..Time.now.utc
              ).exists?
            if notified_yesterday
              next
            else
              notification_count =
                ActivityEvent.where(
                  event: event,
                  user: user,
                  created_at: 3.days.ago.beginning_of_day..Time.now.utc
                ).count
            end

            next if notification_count >= 3
          end
          ActivityEvent.create(
            event: event,
            user: user,
            meta: {
              id: account_id,
              balance: account.raw_balance_data.available_balance
            }
          )
        end
      else
        Account.find_each do |a|
          BalanceNotificationJob.perform_later(account_id: a.id)
        end
      end
    end
  end
end

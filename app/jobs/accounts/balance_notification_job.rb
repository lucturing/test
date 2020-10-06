module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        return false unless account && account.funded?
        to_notify = account.users.where(push_balance_updates: true)
        return false if to_notify.empty?

        bp =
          Accounts::BalancePresenter.new(account: account, force_realtime: true)
            .present
        event =
          if bp.total_balance <= 0
            'low_balance_update'
          else
            if bp.bill_reserve_balance < bp.bill_reserve_target_balance
              'low_bill_reserve_update'
            else
              'balance_update'
            end
          end
        to_notify.map do |user|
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

module Accounts
  class BalanceNotificationJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        account = Account.find_by(id: account_id)
        return false unless account

        bp = Accounts::BalancePresenter.new(account: account).present
        event =
          if account.funded?
            if bp.total_balance <= 0
              'low_balance_update'
            elsif bp.bill_reserve_balance < bp.bill_reserve_target_balance
              'low_bill_reserve_update'
            else
              'balance_update'
            end
          else
            'balance_update'
          end
        account.users.map do |user|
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
        User.where(push_balance_updates: true).find_each do |user|
          user.accounts.map do |a|
            BalanceNotificationJob.perform_later(account_id: a.id)
          end
        end
      end
    end
  end
end

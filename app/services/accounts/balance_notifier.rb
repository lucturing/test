module Accounts
  class BalanceNotifier
    attr_reader :account

    delegate :total_balance,
             :bill_reserve_balance,
             :bill_reserve_target_balance,
             :available_checking_balance,
             to: :balances

    def initialize(account:)
      @account = account
    end

    def balances
      @balances ||=
        Accounts::BalancePresenter.new(account: account, force_realtime: true)
          .present
    end

    def process
      return false unless account && account.funded?
      to_notify = account.users.where(push_balance_updates: true)
      return false if to_notify.empty?

      balance = total_balance
      transfers_on_hold =
        Transfer.external_for_account_on_hold(
          account: account, range_end: 2.days.from_now.end_of_day
        ).present?
      check_deposits_on_hold =
        CheckDeposit.for_account_on_hold(account: account).present?
      event =
        if transfers_on_hold || check_deposits_on_hold
          balance = available_checking_balance
          'balance_update'
        else
          if total_balance <= 0
            'low_balance_update'
          else
            if bill_reserve_balance < bill_reserve_target_balance
              'low_bill_reserve_update'
            else
              balance = available_checking_balance
              'balance_update'
            end
          end
        end

      to_notify.map do |user|
        ActivityEvent.create(
          event: event,
          user: user,
          meta: {
            id: account.id,
            balance: balance,
            transfers_on_hold: transfers_on_hold,
            check_deposits_on_hold: check_deposits_on_hold
          }
        )
      end
    end
  end
end

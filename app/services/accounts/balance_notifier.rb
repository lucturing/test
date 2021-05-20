module Accounts
  class BalanceNotifier
    attr_reader :account
    attr_reader :user

    delegate :total_balance,
             :bill_reserve_balance,
             :bill_reserve_target_balance,
             :available_checking_balance,
             to: :balances

    def initialize(account:, user:)
      @account = account
      @user = user
    end

    def balances
      @balances ||=
        Accounts::BalancePresenter.new(account: account, force_realtime: true)
          .present
    end

    def process
      return false unless account && account.funded?
      return false unless user.push_balance_updates

      balance = total_balance
      transfers_on_hold =
        Transfer.external_for_account_on_hold(account: account).present?
      check_deposits_on_hold =
        CheckDeposit.for_account_on_hold(account: account).present?
      event =
        if transfers_on_hold || check_deposits_on_hold
          balance = available_checking_balance
          'balance_update'
        else
          if total_balance < 4000
            # TODO:
            # * Send if account balance is under $40 after first time funded
            # * Limit send to 1x week max 3 weeks.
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

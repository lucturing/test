module Accounts
  class BalanceSnapshotter
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def balances
      @balances ||= BalancePresenter.new(account: account).present
    end

    def snapshot
      @snapshot ||=
        BalanceSnapshot.find_by(
          obj: account,
          recorded_at: Time.current.beginning_of_day
        ) ||
          account.balance_snapshots.new(
            recorded_at: Time.current.beginning_of_day
          )
    end

    def capture
      account.update_from_tp

      balance_data = {
        available_balance: balances.total_balance,
        current_balance: balances.total_current_balance,
        savings_balance: balances.savings_balance,
        bill_reserve_target_balance: balances.bill_reserve_target_balance,
        bill_reserve_balance: balances.bill_reserve_balance,
        available_to_spend: balances.available_checking_balance
      }

      begin
        snapshot.update(balance_data)
      rescue ActiveRecord::RecordNotUnique
        @snapshot =
          BalanceSnapshot.find_by(
            obj: account,
            recorded_at: Time.current.beginning_of_day
          )
        @snapshot.update(balance_data)
      end
      account.update_consecutive_overdraft_days
      sync_eod_source_balance(from: Date.yesterday, to: Date.tomorrow)
    end

    # to is non-inclusive
    def sync_eod_source_balance(from: Date.yesterday, to: nil)
      (upstream_eod_data(from: from, to: to) || []).map do |data|
        snap_date = Date.parse(data['date'])
        BalanceSnapshot
          .find_by(
            obj: account,
            recorded_at: snap_date.beginning_of_day..snap_date.end_of_day
          )
          &.update(
            eod_source_balance_in_cents:
              (BigDecimal(data['balance']) * 100).to_i
          )
      end
    end

    # to is non-inclusive
    def upstream_eod_data(from: Date.yesterday, to: nil)
      @upstream_eod_data ||=
        account
          .vault_client
          .account_api
          .daily_balance(
            account: account,
            from_date: from,
            to_date: to || Date.tomorrow
          )
          &.data
          &.data
    end
  end
end

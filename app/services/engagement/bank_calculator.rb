module Engagement
  class BankCalculator
    attr_reader :bank
    SPEND_AVG_THRESHOLD_MONTHS = 6

    def initialize(bank:)
      @bank = bank
    end

    def update_profile
      engagement_record.update(update_params)
    end

    def update_params
      {
        current_bill_reserve_balance: avg_bill_reserve_balance,
        monthly_avg_card_spend: monthly_avg_card_spend,
        monthly_avg_tx_count: monthly_avg_card_volume,
        total_goal_balance: avg_goal_balance
      }
    end

    def avg_goal_balance
      total_goal_bal =
        accounts.joins(:goals).sum('subaccounts.balance_in_cents')
      total_goal_bal / accounts.count
    end

    def avg_bill_reserve_balance
      puts accounts.count
      recorded_date = BalanceSnapshot.maximum(:recorded_at)
      BalanceSnapshot
        .for_accounts
        .where(obj_id: accounts.select(:id), recorded_at: recorded_date)
        .sum(:bill_reserve_balance) / accounts.count
    end

    def monthly_avg_card_volume
      ((card_txes.count.to_f / SPEND_AVG_THRESHOLD_MONTHS) / accounts.count)
        .round(2)
    end

    def monthly_avg_card_spend
      return 0 if accounts.count.zero?
      (
        (
          (card_txes.sum(:amount_in_cents).abs * 1.0) /
            SPEND_AVG_THRESHOLD_MONTHS
        ) / accounts.count
      ).round(2)
    end

    def engagement_record
      @engagement_record ||= ::EngagementProfile.find_or_create_by(source: bank)
    end

    private

    def accounts
      @accounts ||= Account.where(bank: bank).open
    end

    def card_txes
      @card_txes ||=
        Tran
          .where(account: accounts, bank_timestamp: spend_range)
          .where.not(card_id: nil)
    end

    def spend_range
      @spend_range ||= (SPEND_AVG_THRESHOLD_MONTHS.months.ago..Date.current)
    end
  end
end

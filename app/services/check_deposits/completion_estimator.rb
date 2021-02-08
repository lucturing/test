require 'us_bank_holidays'

module CheckDeposits
  class CompletionEstimator
    NEW_HOLD_DAYS = 4 # days
    NORMAL_HOLD_DAYS = 2 # days
    LARGE_DEPOSIT_HOLD_DAYS = 5 # days
    AGE_THRESHOLD = 30 # days
    LARGE_DEPOSIT_LIMIT = 525_000 # $5,250.00

    BLOCKED_DAYS = [0, 6] # Sunday and Saturday - is wday

    attr_accessor :check_deposit

    def initialize(check_deposit:)
      @check_deposit = check_deposit
    end

    def update
      check_deposit.update(completion_estimate: estimate)
      PredictionItem.where(source: check_deposit).resolve if tx
    end

    def tx
      @tx ||= check_deposit.trans.first
    end

    def tx
      @tx ||= check_deposit.trans.first
    end

    def baseline_at
      @baseline_at ||= tx&.occurred_at
    end

    def estimate
      return nil unless baseline_at

      d = next_valid_date(baseline_at)

      days_to_add = hold_days
      while days_to_add > 0
        d = next_valid_date(d + 1.day)
        days_to_add -= 1
      end

      d
    end

    def hold_days
      days =
        if check_deposit.amount_in_cents >= LARGE_DEPOSIT_LIMIT
          LARGE_DEPOSIT_HOLD_DAYS
        elsif check_deposit.to.created_at <= AGE_THRESHOLD.days.ago
          NORMAL_HOLD_DAYS
        else
          NEW_HOLD_DAYS
        end

      # if we have a transaction, and the transaction was created before 3p ET, subtract
      # a day because the creation day is day 1. If after 3p ET, dont count the tx creation date
      # as day 1 overlap.
      tx && tx.created_at.hour < 22 ? days - 1 : days
    end

    def next_valid_date(t)
      t += 1.day while t.wday.in?(BLOCKED_DAYS) || t.to_date.bank_holiday?
      t
    end
  end
end

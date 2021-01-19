require 'us_bank_holidays'

module CheckDeposits
  class CompletionEstimator
    NEW_HOLD_DAYS = 4 # actually five but it shares the first day with the Processing last day
    NORMAL_HOLD_DAYS = 2
    AGE_THRESHOLD = 30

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
      if check_deposit.to.created_at <= AGE_THRESHOLD.days.ago
        NORMAL_HOLD_DAYS
      else
        NEW_HOLD_DAYS
      end
    end

    def next_valid_date(t)
      t += 1.day while t.wday.in?(BLOCKED_DAYS) || t.to_date.bank_holiday?
      t
    end
  end
end

require 'us_bank_holidays'

module Transfers
  class CompletionEstimator
    NEW_HOLD_DAYS = 4 # actually five but it shares the first day with the Processing last day
    NORMAL_HOLD_DAYS = 2
    AGE_THRESHOLD = 30
    PROCESSING_DAYS = 2 # three days but the third is quick into the hold time

    BLOCKED_DAYS = [0, 6] # Sunday and Saturday - is wday

    attr_accessor :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def baseline_at
      if transfer.process_at <= Treasury::Ach.next_standard_time
        Treasury::Ach.next_standard_time
      else
        transfer.process_at
      end
    end

    def estimate
      return nil unless transfer.process_at && account
      return transfer.process_at.beginning_of_day if transfer.book?

      d = next_valid_time(baseline_at)

      # Add each processing day, adjust for blackout days, and continue until processing days to add is 0
      # subtract 1 day assuming day 1 is the first day
      days_to_add = PROCESSING_DAYS + hold_days
      while days_to_add > 0
        d = next_valid_time(d + 1.day)
        days_to_add -= 1
      end

      # final estimate after adjusting for # of processing days where each day cant be a holiday or weekend
      d
    end

    def account
      if transfer.from_type == 'Account'
        transfer.from
      elsif transfer.to_type == 'Account'
        transfer.to
      elsif transfer.from_type == 'Goal'
        transfer.from.users.first.main_account
      elsif transfer.to_type == 'Goal'
        transfer.to.users.first.main_account
      end
    end

    def hold_days
      return 0 if transfer.book?
      if account.created_at < AGE_THRESHOLD.days.ago
        NORMAL_HOLD_DAYS
      else
        NEW_HOLD_DAYS
      end
    end

    def next_valid_time(t)
      t += 1.day while t.wday.in?(BLOCKED_DAYS) || t.to_date.bank_holiday?
      t
    end
  end
end

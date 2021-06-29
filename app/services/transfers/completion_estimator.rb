require 'us_bank_holidays'

module Transfers
  class CompletionEstimator
    NEW_HOLD_DAYS = 5 # actually five but it shares the first day with the Processing last day
    NORMAL_HOLD_DAYS = 2
    AGE_THRESHOLD = 30
    PROCESSING_DAYS = 2 # three days but the third is quick into the hold time
    SAMEDAY_PROCESSING_DAYS = 1

    BLOCKED_DAYS = [0, 6] # Sunday and Saturday - is wday

    attr_accessor :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def baseline_at
      if transfer.process_on <= Treasury::Utils.next_standard_time.to_date
        Treasury::Utils.next_standard_time.to_date
      else
        transfer.process_on
      end
    end

    def banking_days_from(base:, days_to_add:)
      d = next_valid_day(base)
      d2 = days_to_add
      while d2 > 0
        d = next_valid_day(d + 1.day)
        d2 -= 1
      end
      d
    end

    def estimate
      return nil unless transfer.process_on && account
      if transfer.internal_book? || transfer.external_book?
        return transfer.process_on
      end
      return transfer.process_on if transfer.to_type == 'Counterparty'

      if transfer.effective_date
        days = account.transfer_hold_days
        base = transfer.effective_date
      else
        days =
          (
            if transfer.service == 'sameday'
              SAMEDAY_PROCESSING_DAYS
            else
              PROCESSING_DAYS
            end
          ) + account.transfer_hold_days
        base = baseline_at
      end

      banking_days_from(base: base, days_to_add: days)
    end

    def account
      if transfer.from_type == 'Account'
        transfer.from
      elsif transfer.to_type == 'Account'
        transfer.to
      elsif transfer.from_type == 'Goal'
        transfer.from.account
      elsif transfer.to_type == 'Goal'
        transfer.to.account
      end
    end

    def next_valid_day(t)
      t += 1.day while t.wday.in?(BLOCKED_DAYS) || t.to_date.bank_holiday?
      t
    end
  end
end

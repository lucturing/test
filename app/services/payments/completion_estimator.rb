module Payments
  class CompletionEstimator
    def initialize(
      immediate: false,
      send_on: nil,
      sent_on: nil,
      processing_days: 0,
      hold_days:
    )
      @immediate = immediate
      @send_on = send_on
      @sent_on = sent_on
      @processing_days = processing_days
      @hold_days = hold_days
    end

    def estimate
      if immediate
        return sent_on || send_on
      elsif sent_on.present?
        banking_days_from(base: sent_on, days_to_add: hold_days)
      elsif send_on.present?
        banking_days_from(
          base: adjusted_send_on,
          days_to_add: processing_days + hold_days
        )
      else
        nil
      end
    end

    private

    attr_reader :immediate, :send_on, :sent_on, :hold_days, :processing_days

    def adjusted_send_on
      if send_on <= Treasury::Utils.next_standard_time.to_date
        Treasury::Utils.next_standard_time.to_date
      else
        next_valid_day(send_on)
      end
    end

    def next_valid_day(t)
      t += 1.day while t.saturday? || t.sunday? || t.to_date.bank_holiday?
      t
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
  end
end

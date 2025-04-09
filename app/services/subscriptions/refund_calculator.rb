module Subscriptions
  class RefundCalculator
    attr_reader :subscription

    def initialize(subscription:)
      @subscription = subscription
    end

    def amount_in_cents
      return 0 unless subscription.yearly?
      unless subscription.last_billed_invoice&.status ==
             SubscriptionInvoice::COMPLETED_KEY
        return 0
      end
      return 0 unless within_refund_window?

      per_month = (subscription.last_billed_invoice.amount_in_cents / 12)
      monthly_total = months_since_last_billing * per_month
      refund = subscription.last_billed_invoice.amount_in_cents - monthly_total

      if refund < 0 || refund > subscription.last_billed_invoice.amount_in_cents
        0
      else
        refund
      end
    end

    def within_refund_window?
      true
      # less than 8 months since last billing
      # commented out for sunset
      # months_since_last_billing < 8
    end

    def months_since_last_billing
      return @months if @months

      @months = 0
      i = subscription.last_billed_invoice.date_of_billing
      while i <= Date.today
        @months += 1
        i += 1.month
      end
      @months
    end
  end
end

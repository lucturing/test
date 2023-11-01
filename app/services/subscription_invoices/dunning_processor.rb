module SubscriptionInvoices
  class DunningProcessor
    attr_reader :invoice

    def initialize(invoice:)
      @invoice = invoice
    end

    def grace_period_exceeded?
      invoice.date_of_billing < GRACE_PERIOD_DAYS.days.ago.to_date
    end

    def process
      unless invoice.status == SubscriptionInvoice::BILLING_ERROR_KEY
        return false
      end

      if invoice.grace_period_exceeded?
        handle_termination
        return true
      end

      # if this succeeds billing, the dunning was successful and will
      # not rerun. If this results failure again, it will retry on
      # the next run.
      reprocessor.process
    end

    def reprocessor
      @reprocessor ||= SubscriptionsInvoices::Processor.new(invoice: invoice)
    end

    def handle_termination
      invoice.update(
        billing_cancelation_reason: 'exceeded grace period',
        billing_canceled_at: Time.current,
        status: SubscriptionInvoice::DEAD_KEY
      )
      subscription_canceler.process(revoke_features_immediately: true)
    end

    def subscription_canceler
      @subscription_canceler ||=
        Subscriptions::Canceler.new(
          subscription: invoice.subscription,
          code: Subscription::DUNNING_CANCEL_CODE,
          canceler: Admin.system_account
        )
    end
  end
end

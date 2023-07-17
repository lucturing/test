module SubscriptionInvoices
  class Processor
    attr_reader :invoice, :ia

    def initialize(invoice:)
      @invoice = invoice
    end

    def process
      return if invoice.completed? || invoice.canceled?

      if invoice.account.last_available_balance < invoice.amount_in_cents
        mark_billing_failed
        return
      end

      if invoice.amount_in_cents.zero?
        mark_billing_complete
        return
      end

      @ia = charger.process
      if charger.errors.present?
        mark_billing_failed
      else
        ia.process
        mark_billing_complete
      end

      Subscription.find(invoice.subscription_id).create_subscription_invoices
    end

    def charger
      @charger ||=
        InternalAdjustments::ChargeCreator.new(
          source: invoice,
          billing_account: invoice.account,
          ikey: ikey
        )
    end

    def ikey
      "charge-subscription-invoice-#{invoice.id}"
    end

    def mark_billing_complete
      invoice.update(
        billing_completed_at: Time.current,
        status: SubscriptionInvoice::COMPLETED_KEY
      )
    end

    def mark_billing_failed
      ErrorLog.create(
        location: "#{self.class.name}#process",
        message: 'Subscription failed to charge fee',
        data: charger.errors,
        source: invoice,
        escalation: ErrorLog::SRE_ESCALATION
      )
      invoice.update(billing_status: SubscriptionInvoice::BILLING_ERROR_KEY)
    end
  end
end

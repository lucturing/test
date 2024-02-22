module SubscriptionInvoices
  class Processor
    attr_reader :invoice, :ia, :no_notify, :no_invoice_creator

    def initialize(invoice:, no_notify: false, no_invoice_creator: false)
      @invoice = invoice
      @no_notify = no_notify
      @no_invoice_creator = no_invoice_creator
    end

    def process
      return if invoice.completed? || invoice.canceled?

      if invoice.amount_in_cents.zero?
        mark_billing_complete
        unless no_invoice_creator
          invoice.subscription.create_subscription_invoices
        end
        return true
      end

      if invoice.account.last_available_balance < invoice.amount_in_cents
        mark_billing_failed(error: 'insufficient funds')
        return false
      end

      @ia = charger.process
      if charger.errors.present?
        mark_billing_failed
      else
        ia.processor.process
        if ia.processor.errors.present?
          mark_billing_failed(
            error: ia.processor.errors.map(&:values).flatten.join(', ')
          )
          return false
        else
          mark_billing_complete
        end
      end

      unless no_invoice_creator
        invoice.subscription.create_subscription_invoices
      end
      invoice.account.trigger_client_update
    end

    def charger
      @charger ||=
        InternalAdjustments::ChargeCreator.new(
          source: invoice,
          billing_account: invoice.account,
          ikey: "charge-subscription-invoice-#{invoice.id}"
        )
    end

    def mark_billing_complete
      invoice.update(
        billing_completed_at: Time.current,
        status: SubscriptionInvoice::COMPLETED_KEY,
        error_message: nil
      )
    end

    def mark_billing_failed(error: nil)
      ErrorLog.create(
        location: "#{self.class.name}#process",
        message: 'Subscription failed to charge fee',
        data: charger.errors,
        source: invoice,
        escalation: ErrorLog::SRE_ESCALATION
      )
      invoice.update(
        status: SubscriptionInvoice::BILLING_ERROR_KEY,
        error_message: error
      )
      if ia&.persisted?
        ia.update(
          idempotency_key: "#{ia.idempotency_key}-failed-#{Time.current.to_i}"
        )
      end
      invoice.notify_subscribers unless no_notify
    end
  end
end

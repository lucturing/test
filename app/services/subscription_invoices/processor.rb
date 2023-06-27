module SubscriptionInvoices
  class Processor
    attr_reader :invoice

    def initialize(invoice:)
      @invoice = invoice
    end

    def process
      return if invoice.completed? || invoice.canceled?
      invoice.update(
        status: SubscriptionInvoice::COMPLETED_KEY,
        billing_completed_at: Time.current
      )
      invoice.subscription.create_subscription_invoices
    end
  end
end

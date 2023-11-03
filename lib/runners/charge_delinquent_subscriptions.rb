subscription_ids = [236, 262, 266, 275]

results = nil
begin
  results =
    CSV.generate do |csv|
      csv << %w[subscription_id household_id billing_account_id invoice_status]

      subscription_ids.each do |subscription_id|
        subscription = Subscription.find(subscription_id)
        invoice =
          subscription
            .subscription_invoices
            .where(status: SubscriptionInvoice::BILLING_ERROR_KEY)
            .last

        SubscriptionInvoices::Processor.new(invoice: invoice).process
        if invoice.reload.status == SubscriptionInvoice::COMPLETED_KEY
          invoice.update(error_message: nil)
        end
        csv << [
          subscription_id,
          subscription.subscriber_id,
          subscription.billing_account_id,
          invoice.reload.status
        ]
      end
    end
end

module SubscriptionInvoices
  class ProcessorJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        invoice = SubscriptionInvoice.find(id)
        SubscriptionInvoices::Processor.new(invoice: invoice).process
      else
        SubscriptionInvoice
          .unprocessed
          .where(date_of_billing: Date.today)
          .pluck(:id)
          .map { |id| ProcessorJob.perform_later(id: id) }
      end
    end
  end
end

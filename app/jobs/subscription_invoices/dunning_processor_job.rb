module SubscriptionInvoices
  class DunningProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        SubscriptionInvoices::DunningProcessor.new(
          invoice: SubscriptionInvoice.find(id)
        ).process
      else
        SubscriptionInvoice
          .for_dunning
          .pluck(:id)
          .map { |id| DunningProcessorJob.perform_later(id: id) }
      end
    end
  end
end

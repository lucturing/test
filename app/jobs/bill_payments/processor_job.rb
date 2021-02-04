module BillPayments
  class ProcessorJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        bp = BillPayment.find_by(id: id)
        if bp
          Processor.new(bill_payment: bp).process
        else
          raise SafeJobRetryError.new
        end
      else
        BillPayment.enqueue_eligible_for_processing
      end
    end
  end
end

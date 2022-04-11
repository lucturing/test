module BillPayments
  class CompleteTrackedJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        bp = BillPayment.find_by(id: id)
        bp.completed! if bp.present?
      else
        BillPayment.enqueue_eligible_for_completion
      end
    end
  end
end

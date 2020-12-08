module BillPayments
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        BillPayment.find_by(id: id).update_from_tp
      else
        BillPayment.enqueue_eligible_for_update
      end
    end
  end
end

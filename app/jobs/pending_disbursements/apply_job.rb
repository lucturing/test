module PendingDisbursements
  class ApplyJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        pd = PendingDisbursement.find_by(id: id)
        pd.process if pd
      else
        PendingDisbursement.enqueue_eligible_disbursements
      end
    end
  end
end

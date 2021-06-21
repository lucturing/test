module PendingDisbursements
  class ApplyJob < ActiveJob::Base
    queue_as :low

    def perform(target_id: nil)
      if target_id
        PendingDisbursement.where(target_id: target_id).for_today_processing
          .map { |pd| pd.process if pd }
      else
        PendingDisbursement.enqueue_eligible_disbursements
      end
    end
  end
end

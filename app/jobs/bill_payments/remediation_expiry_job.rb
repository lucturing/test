module BillPayments
  class RemediationExpiryJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        bp = BillPayment.find_by(id: id)
        bp.update(remediation_expired_at: Time.now.utc) if bp
      else
        BillPayment.enqueue_eligible_for_expiry
      end
    end
  end
end

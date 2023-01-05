module Bills
  class EnsureUpcomingPaymentsJob < ActiveJob::Base
    queue_as :low

    def perform(bill_id: nil)
      if bill_id.blank?
        Bill.enqueue_future_payment_creation
      else
        bill = Bill.find_by(id: bill_id)
        raise SafeJobRetryError.new if bill.blank?
        bill.create_upcoming_payments
      end
    end
  end
end

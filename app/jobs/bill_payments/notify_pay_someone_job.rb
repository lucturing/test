module BillPayments
  class NotifyPaySomeoneJob < ActiveJob::Base
    queue_as :low

    def perform
      BillPayment.enqueue_pay_someone_notifications
    end
  end
end

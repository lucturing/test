module PaySomeone
  class NotifyRecipientsJob < ActiveJob::Base
    queue_as :low

    def perform(obj_id: nil, obj_type: nil)
      return unless obj_id && obj_type

      if obj_type == 'Transfer'
        obj = Transfer.find_by(id: obj_id, counterparty_notified_at: nil)
        TransferMailer.counterparty_notification(transfer: obj).deliver if obj
      elsif obj_type == 'BillPayment'
        obj = BillPayment.find_by(id: obj_id, counterparty_notified_at: nil)
        if obj
          BillPaymentMailer.counterparty_notification(bill_payment: obj).deliver
        end
      end
    end
  end
end

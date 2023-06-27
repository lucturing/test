module PaySomeone
  class NotifyRecipientsJob < ActiveJob::Base
    queue_as :low

    def perform(obj_id: nil, obj_type: nil)
      return unless obj_id && obj_type

      if obj_type == 'Transfer'
        obj = Transfer.find_by(id: obj_id, counterparty_notified_at: nil)
        case obj.to
        when Account
          # TODO: send Zeta pay mailer
        when Counterparty
          if obj && !obj.counterparty_notified_at
            TransferMailer.counterparty_notification(transfer: obj).deliver
          end
        end

        obj.update(counterparty_notified_at: Time.now.utc)
      elsif obj_type == 'BillPayment'
        obj = BillPayment.find_by(id: obj_id, counterparty_notified_at: nil)

        if obj && !obj.counterparty_notified_at
          BillPaymentMailer.counterparty_notification(bill_payment: obj).deliver
        end

        obj.update(counterparty_notified_at: Time.now.utc)
      end
    end
  end
end

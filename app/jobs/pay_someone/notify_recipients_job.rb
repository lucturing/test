module PaySomeone
  class NotifyRecipientsJob < ActiveJob::Base
    queue_as :low

    # @TODO - move to Transfers namespace
    def perform(obj_id: nil, obj_type: nil)
      return unless obj_id && obj_type
      obj = Transfer.find_by(id: obj_id, counterparty_notified_at: nil)

      return unless obj

      if obj_type == 'Transfer'
        case obj.to
        when Account
          # TODO: send Zeta pay mailer
        when Counterparty
          if obj && !obj.counterparty_notified_at
            TransferMailer.counterparty_notification(transfer: obj).deliver
          end
        end

        obj.update(counterparty_notified_at: Time.now.utc)
      end
    end
  end
end

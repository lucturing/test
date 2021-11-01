module Mailers
  class WireMailerJob < ActiveJob::Base
    attr_reader :event, :transfer
    queue_as :low

    def perform(transfer_id:, event:)
      @transfer = Transfer.find_by(id: transfer_id)
      @event = event
      raise SafeJobRetryError unless transfer.present?

      return false unless transfer.wire?

      record_send!
      WireMailer.send(event, user: transfer.creator, transfer: transfer)
        .deliver_now
    rescue ActiveRecord::RecordNotUnique
      # already sent, ignore
      nil
    end

    def record_send!
      IdempotencyKey.create(
        key:
          "#{self.class.name}.#{transfer.creator_id}.#{transfer.id}.#{event}",
        location: self.class.name,
        user_id: transfer.creator_id
      )
    end
  end
end

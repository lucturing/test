module Mailers
  class WireMailerJob < ActiveJob::Base
    attr_reader :event, :transfer
    queue_as :low

    def perform(transfer_id:, event:)
      @transfer = Transfer.find_by(id: transfer_id)
      @event = event
      raise SafeJobRetryError unless transfer.present?

      transfer
        .account
        .users
        .each do |user|
          begin
            record_send!(user)
            WireMailer.send(event, user: user, transfer: transfer).deliver
          rescue ActiveRecord::RecordNotUnique
            # already sent, ignore
            next
          end
        end
    end

    def record_send!(user)
      IdempotencyKey.create(
        key: "#{self.class.name}.#{user.id}.#{transfer.id}.#{event}",
        location: self.class.name,
        user_id: user.id
      )
    end
  end
end

# frozen_string_literal: true

class TpConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      begin
        Webhooks::TreasuryPrime.new(
          record:
            WebhookRecord.create(source: 'hook.tp', params: message.payload)
        ).process
        mark_as_consumed(message)
      end
    end
  end
end

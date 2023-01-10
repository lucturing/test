# frozen_string_literal: true

class TpConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      begin
        record =
          WebhookRecord.create(source: 'hook.tp', params: message.payload)
        Webhooks::TreasuryPrimeJob.perform_later(id: record.id)
        mark_as_consumed(message)
      end
    end
  end
end

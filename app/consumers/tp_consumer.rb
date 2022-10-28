# frozen_string_literal: true

class TpConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      begin
        Webhooks::TreasuryPrime.new(
          record: WebhookRecord.create(source: 'hook', params: message.payload)
        ).process
      end
    end
  end
end

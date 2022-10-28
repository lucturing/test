# frozen_string_literal: true

class PlaidConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      PlaidApi::WebhookHandler.new(
        record: WebhookRecord.create(source: 'hook', params: message.payload)
      ).process
    end
  end
end

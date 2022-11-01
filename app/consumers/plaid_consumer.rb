# frozen_string_literal: true

class PlaidConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      PlaidApi::WebhookHandler.new(
        record:
          WebhookRecord.create(source: 'hook.plaid', params: message.payload)
      ).process
      mark_as_consumed(message)
    end
  end
end

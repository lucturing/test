# frozen_string_literal: true

class PlaidConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      PlaidApi::WebhookHandler.new(
        record: OpenStruct.new(params: message.payload)
      ).process
    end
  end
end

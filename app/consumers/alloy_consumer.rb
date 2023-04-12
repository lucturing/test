# frozen_string_literal: true

class AlloyConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      begin
        record =
          WebhookRecord.create(source: 'hook.alloy', params: message.payload)
        Webhooks::AlloyJob.perform_later(id: record.id)
        mark_as_consumed(message)
      end
    end
  end
end

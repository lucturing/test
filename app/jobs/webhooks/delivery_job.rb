module Webhooks
  class DeliveryJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      wm = WebhookMessage.find_by(id: id)
      raise SafeJobRetryError unless wm

      Webhooks::Delivery.new(webhook_message: wm).process
    end
  end
end

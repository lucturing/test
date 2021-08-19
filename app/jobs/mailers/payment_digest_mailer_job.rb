module Mailers
  class PaymentDigestMailerJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        digest = PaymentDigest.find_by(id: id)
        raise SafeJobRetryError unless digest
        return if digest.delivered_at.present?

        digest.deliver
      else
        PaymentDigest.enqueue_ready_for_delivery
      end
    end
  end
end

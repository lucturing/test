module Mailers
  class TransferDigestMailerJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        digest = TransferDigest.find_by(id: id)
        raise SafeJobRetryError unless digest
        return if digest.delivered_at.present?

        digest.deliver
      else
        TransferDigest.enqueue_ready_for_delivery
      end
    end
  end
end

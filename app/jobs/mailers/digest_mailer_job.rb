module Mailers
  class DigestMailerJob < ActiveJob::Base
    queue_as :low

    def perform
      MessageDigest.ready_to_deliver.map(&:deliver)
    end
  end
end

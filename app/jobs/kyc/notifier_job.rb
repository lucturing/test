module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(kyc_datum:)
      Kyc::ManualReview::Notifier.new(kyc_datum).process if kyc_datum
    end
  end
end

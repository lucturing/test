module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(kyc_datum:)
      Kyc::ManualReview::Notifier.new(kyc_datum).process
    end
  end
end

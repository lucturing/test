module Kyc
  class NotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      datum = KycDatum.find_by(id: id)
      if datum.blank?
        raise SafeJobRetryError, "KycDatum with id ##{id} not yet found"
      end

      Kyc::ManualReview::Notifier.new(datum).process if datum
    end
  end
end

module Kyc
  class ReredactJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        KycDatum.find_by(id: id).reredact
      else
        KycDatum
          .all
          .pluck(:id)
          .map { |id| Kyc::ReredactJob.perform_later(id: id) }
      end
    end
  end
end

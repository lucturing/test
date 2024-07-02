module IncomingAches
  class RiskScoreJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        IncomingAches::IdentityMatcher.new(record: IncomingAchDatum.find(id)).process
      else
        IncomingAchDatum.where(risk_score: nil).find_each do |record|
          IncomingAches::RiskScoreJob.perform_later(id: record.id)
        end
      end
    end
  end
end

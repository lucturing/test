module Referrals
  class FraudAnalysisJob < ActiveJob::Base
    queue_as :low

    def perform(referral_log_id: nil)
      # TODO: When we need to evaluate referral logs for fraudy behavior
      #  individually and not just at the link level, kick off this job
      #  at appropriate touchpoints (referred account close, dormant, $0 bal, etc)
      if referral_log_id.present?
        log = ReferralLog.find_by(id: referral_log_id)
        Fraud::Referrals::LogAnalyzer.new(referral_log: log).process
      else
        ReferralLog
          .unflagged
          .pluck(:id)
          .each do |id|
            Referrals::FraudAnalysisJob.perform_later(referral_log_id: id)
          end
      end
    end
  end
end

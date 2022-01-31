module Referrals
  class FraudAnalysisJob < ActiveJob::Base
    queue_as :low

    def perform(referral_log_id: nil)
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

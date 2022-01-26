module Referrals
  class PayoutJob < ActiveJob::Base
    queue_as :low

    def perform(referral_log_id: nil)
      if referral_log_id.present?
        log = ReferralLog.find_by(id: referral_log_id)
        Referrals::Payout.new(referral_log: log).process
      else
        ReferralLog
          .for_processing_on(Date.current)
          .pluck(:id)
          .each { |id| Referrals::PayoutJob.perform_later(referral_log_id: id) }
      end
    end
  end
end

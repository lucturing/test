module Referrals
  class ExpirationJob < ActiveJob::Base
    queue_as :low
    DEFAULT_REASON = 'impression older than offer limit'

    def perform
      ReferralLog
        .impressions
        .not_expired
        .map do |rl|
          if rl.impression_expired?
            rl.update(expired_at: Time.now, expired_reason: DEFAULT_REASON)
          else
            next
          end
        end
    end
  end
end

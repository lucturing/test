module Referrals
  class ExpirationJob < ActiveJob::Base
    queue_as :low

    def perform
      ReferralLog
        .where(converted_at: nil)
        .map do |rl|
          if rl.impression_expired?
            rl.update(
              expired_at: Time.now,
              expired_reason: 'impression older than offer limit'
            )
          else
            next
          end
        end
    end
  end
end

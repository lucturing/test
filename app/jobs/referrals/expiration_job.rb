module Referrals
  class ExpirationJob < ActiveJob::Base
    queue_as :low
    IMPRESSION_EXPIRATION_DEFAULT = 'impression older than offer limit'
    CONVERSION_EXPIRATION_DEFAULT = 'conversion older than offer limit'

    def perform
      ReferralLog
        .impressions
        .not_expired
        .map do |rl|
          if rl.impression_expired?
            rl.update(
              expired_at: Time.now,
              expired_reason: IMPRESSION_EXPIRATION_DEFAULT
            )
          else
            next
          end
        end

      ReferralLog
        .partially_converted
        .not_expired
        .map do |rl|
          if rl.conversion_expired?
            rl.update(
              expirated_at: Time.now,
              expired_reason: CONVERSION_EXPIRATION_DEFAULT
            )
          else
            next
          end
        end
    end
  end
end

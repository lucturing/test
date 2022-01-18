module Referrals
  class Conversion
    attr_reader :token, :user
    def initialize(token:, user:)
      @token = token
      @user = user
    end

    def convert
      return if user.blank? || referral_log.blank?

      referral_log.update(converted_at: Time.current, referred_user: user)
    end

    private

    def referral_log
      @referral_log ||=
        ReferralLog.not_expired.not_converted.find_by(token: token)
    end
  end
end

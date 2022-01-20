module Referrals
  class Conversion
    attr_reader :user, :token, :account
    def initialize(user:, token: nil, account: nil)
      @user = user
      @token = token
      @account = account
    end

    def record
      return if user.blank? || unclaimed_log.blank?

      # These records should get expired daily, but just in case:
      return if unclaimed_log.impression_expired?

      unclaimed_log.update(referred_user: user)
    end

    def convert
      return if user.blank? || existing_referral_log.blank?

      # These records should get expired daily, but just in case:
      return if existing_referral_log.impression_expired?

      log_blank_account_conversion if account.blank?

      if existing_referral_log.converted_at.blank?
        existing_referral_log.update(
          referred_account: account,
          converted_at: Time.current
        )
      end
    end

    def convert_full
      return if user.blank? || existing_referral_log.blank?

      # These records should get expired daily, but just in case:
      return if existing_referral_log.conversion_expired?

      if existing_referral_log.converted_full_at.blank?
        existing_referral_log.update(
          converted_full_at: Time.current,
          process_on: Date.current + 1.day
        )
      end
    end

    private

    def unclaimed_log
      @unclaimed_log ||=
        ReferralLog.not_expired.not_claimed.valid.find_by(token: token)
    end

    def existing_referral_log
      @existing_referral_log ||=
        ReferralLog.not_expired.valid.find_by(referred_user: user)
    end

    def log_blank_account_conversion
      ErrorLog.create(
        location: "#{self.class}#convert",
        message:
          "Conversion requested for ReferralLog ##{existing_referral_log.id}, but provided blank account",
        data: {
          token: token,
          referred_user_id: user.id
        },
        source: existing_referral_log
      )
    end
  end
end

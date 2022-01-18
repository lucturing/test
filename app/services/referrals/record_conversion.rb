module Referrals
  class RecordConversion
    attr_reader :referral_token, :user
    def initialize(referral_token:, user:)
      @referral_token = referral_token
      @user = user
    end

    def process; end
  end
end

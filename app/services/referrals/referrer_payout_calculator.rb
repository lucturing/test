module Referrals
  class ReferrerPayoutCalculator
    attr_reader :log, :payout_code, :utilization
    delegate :referral_link, to: :log
    delegate :owner, to: :referral_link
    delegate :active_referral_offer, to: :owner

    def initialize(referral_log:)
      @log = referral_log
      @utilization = get_utilization
      @payout_code = derive_payout_code
    end

    def payout_in_cents
      @payout_in_cents ||=
        if log_invalid? || maxed_out?
          0
        elsif pay_partial?
          payout_remaining
        else
          log.referrer_payout_in_cents
        end
    end

    def get_utilization
      return nil unless owner.is_a?(User)

      InternalAdjustment
        .where(
          to: owner.accounts,
          code: Referrals::Payout::REFERRER_CODE,
          processing_completed_at: 30.days.ago..Time.current
        )
        .sum(:amount_in_cents)
    end

    private

    def derive_payout_code
      if log_invalid?
        ReferralLog::INVALIDATED_STATUS
      elsif maxed_out?
        ReferralLog::MAXED_OUT_STATUS
      elsif pay_partial?
        ReferralLog::PARTIAL_STATUS
      else
        ReferralLog::EARNED_STATUS
      end
    end

    def log_invalid?
      log.converted_full_at.blank? || log.invalid? ||
        referral_link&.deactivated?
    end

    def pay_partial?
      @pay_partial ||= payout_remaining < log.referrer_payout_in_cents
    end

    def maxed_out?
      @maxed_out ||=
        utilization >= active_referral_offer.max_referrer_payout_in_cents
    end

    def payout_remaining
      @payout_remaining ||=
        active_referral_offer.max_referrer_payout_in_cents - utilization
    end
  end
end

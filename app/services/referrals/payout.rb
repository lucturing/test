module Referrals
  class Payout
    INTERNAL_ADJUSTMENT_CODE = 'referral_conversion'

    attr_reader :log
    delegate :referral_offer, :referral_link, to: :log

    def initialize(referral_log:)
      @log = referral_log
    end

    def process
      return if log.blank? || log.processed_at?
      return record_processing if log.invalid? || referral_link.deactivated?

      pay_referrer
      pay_referred
      record_processing
    end

    private

    def pay_referred
      if referred_account.blank?
        # shouldn't get here; might need intervention
        return ErrorLog.new
      end

      ia =
        InternalAdjustment.create(
          creator: Admin.system_account,
          from: InternalAccount.fees_account,
          to: referred_account,
          code: INTERNAL_ADJUSTMENT_CODE,
          amount_in_cents: referral_offer.referred_payout_in_cents,
          source: log,
          idempotency_key: "referral_conversion_referred_#{log.id}"
        )
      ia.process
    end

    def pay_referrer
      if referrer_account.blank?
        # shouldn't get here; might need intervention
        return ErrorLog.new
      end

      if referrer_maxed_out?
        log.cancel_payout(reason: 'You’ve maxed out on your referrals.')
        return
      end

      ia =
        InternalAdjustment.create(
          creator: Admin.system_account,
          from: InternalAccount.fees_account,
          to: referrer_account,
          code: INTERNAL_ADJUSTMENT_CODE,
          amount_in_cents: referral_offer.referrer_payout_in_cents,
          source: log,
          idempotency_key: "referral_conversion_referrer_#{log.id}"
        )
      ia.process
    end

    def referrer_maxed_out?
      total_payout =
        InternalAdjustment
          .where(
            to: referrer.accounts,
            code: INTERNAL_ADJUSTMENT_CODE,
            processing_completed_at: 30.days.ago..Time.current
          )
          .sum(:amount_in_cents)
      total_payout + referral_offer.referrer_payout_in_cents >=
        referral_offer.max_referrer_payout_in_cents
    end

    def record_processing
      log.update!(processed_at: Time.current)
    end

    def referred_account
      # TODO: Update this logic once we allow users to choose their disbursement account
      @referred_account ||= referred.accounts.open.not_pending_closure.fbo.first
    end

    def referred
      @referred ||= log.referred_user
    end

    def referrer_account
      # TODO: Update this logic once we allow users to choose their disbursement account
      @referrer_account ||= referrer.accounts.open.not_pending_closure.fbo.first
    end

    def referrer
      @referrer ||= referral_link.owner
    end
  end
end

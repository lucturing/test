module Referrals
  class Payout
    REFERRER_CODE = 'referral_conversion_referrer'
    REFERRED_CODE = 'referral_conversion_referred'

    attr_reader :log
    delegate :referral_link, to: :log
    delegate :owner, :referral_offer, to: :referral_link
    delegate :active_referral_offer, to: :owner

    def initialize(referral_log:)
      @log = referral_log
    end

    def process
      return if log.blank? || log.processed_at?
      return record_processing if log.invalid? || referral_link.deactivated?

      if referral_offer.referrer_payout_in_cents > 0 &&
           log.referrer_payout_in_cents > 0
        pay_referrer
      end
      if referral_offer.referred_payout_in_cents > 0 &&
           log.referred_payout_in_cents > 0
        pay_referred
      end
      record_processing
    end

    private

    def pay_referred
      if referred_account.blank?
        return(
          create_error_log(
            :pay_referred,
            'Cannot pay out referral: No eligible referred account found'
          )
        )
      end

      create_internal_adjustment(
        to: referred_account,
        code: REFERRED_CODE,
        amount_in_cents: referred_payout_in_cents,
        idempotency_key: "referral_conversion_referred_#{log.id}"
      )
    end

    def can_pay_referred?
      return false if log.invalid? || referral_link.deactivated?
      referred_account.present?
    end

    def pay_referrer
      return unless referrer.is_a?(User)

      if referrer_account.blank?
        return(
          create_error_log(
            :pay_referrer,
            'Cannot pay out referral: No eligible referrer account found'
          )
        )
      end

      if referrer_maxed_out?
        log.cancel_payout(code: ReferralLog::MAXED_OUT_STATUS)
        return
      end

      create_internal_adjustment(
        to: referrer_account,
        code: REFERRER_CODE,
        amount_in_cents: referrer_calc.payout_in_cents,
        idempotency_key: "referral_conversion_referrer_#{log.id}"
      )
    end

    def referrer_gets_partial_payout?
      referrer_calc.payout_code == ReferralLog::PARTIAL_STATUS
    end

    def referrer_maxed_out?
      referrer_calc.payout_code == ReferralLog::MAXED_OUT_STATUS
    end

    def create_internal_adjustment(
      to:,
      amount_in_cents:,
      idempotency_key:,
      code:
    )
      begin
        ia =
          InternalAdjustment.create(
            creator: Admin.system_account,
            from: InternalAccount.fees_account,
            to: to,
            code: code,
            amount_in_cents: amount_in_cents,
            source: log,
            idempotency_key: idempotency_key
          )
      rescue ActiveRecord::RecordNotUnique => e
        # payment has already been created; nothing to do here
        return
      end

      processor = InternalAdjustments::Processor.new(ia: ia)

      if processor.process
        ia
      else
        return(
          create_error_log(
            :pay_referred,
            'Could not process InternalAdjustment for referral conversion payout',
            { processor_errors: processor.errors }
          )
        )
      end
    end

    def record_processing
      log.update(
        actual_referrer_payout_in_cents: referrer_calc.payout_in_cents,
        referrer_payout_cap_utilization: referrer_calc.get_utilization,
        referrer_payout_code: referrer_calc.payout_code,
        referred_payout_in_cents: referred_payout_in_cents,
        referred_payout_code: referred_payout_code,
        processed_at: Time.current
      )
    end

    def referred_account
      @referred_account ||=
        referred.accounts.open.not_pending_closure.fbo.find_by(
          id: log.referred_account_id
        )
    end

    def referred
      @referred ||= log.referred_user
    end

    def referrer_account
      # TODO: Update this logic once we allow users to choose their disbursement account
      @referrer_account ||=
        case referrer
        when User
          referrer.accounts.open.not_pending_closure.fbo.first
        else
          nil
        end
    end

    def referrer
      @referrer ||= referral_link.owner
    end

    def referred_payout_code
      return ReferralLog::EARNED_STATUS if referred_payout_in_cents > 0
      if log.invalid? || referral_link.deactivated?
        return ReferralLog::INVALIDATED_STATUS
      end
    end

    def referred_payout_in_cents
      @referred_payout_in_cents ||=
        can_pay_referred? ? log.referred_payout_in_cents : 0
    end

    def referrer_calc
      @referrer_calc ||=
        Referrals::ReferrerPayoutCalculator.new(referral_log: log)
    end

    def create_error_log(method, message, data = {})
      (
        ErrorLog.create(
          location: "#{self.class}##{method}",
          message: message,
          data:
            data.merge(
              referrer_user_id: referrer&.id,
              referred_user_id: referred&.id,
              referred_account_id: log&.referred_account_id,
              referral_offer_id: active_referral_offer&.id,
              referral_link_id: referral_link&.id,
              referral_log_id: log&.id
            ),
          source: log
        )
      )
    end
  end
end

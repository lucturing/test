module Counterparties
  class RiskUpdater
    XFER_MIN_COUNT = 3
    XFER_DAYS_AGO = -12

    attr_reader :counterparty

    delegate :zeta_identity_assessment,
             :risk_score,
             :risk_overrider,
             to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def process
      return if risk_overrider.present?
      return true if risk_score == Counterparty::LOW_RISK_SCORE
      if is_low_risk?
        counterparty.update_risk_score(Counterparty::LOW_RISK_SCORE)
      else
        counterparty.update_risk_score(Counterparty::HIGH_RISK_SCORE)
        if should_lock_accounts?
          counterparty
            .creator
            .accounts
            .map do |a|
              Accounts::Locker
                .new(
                  account: a,
                  lock_type: 'hard',
                  reason: 'Investigating ACH Counterparty'
                )
                .lock(lock_causing_object: counterparty, system_locked: true)
            end
        end
      end
    end

    def should_lock_accounts?
      return false if ENV['CP_RISK_ACCT_LOCK_OFF'] == 'true'
      zeta_identity_assessment.in?(
        Counterparties::IdentityMatcher::ACCOUNT_LOCK_KEYS
      )
    end

    def is_low_risk?
      if zeta_identity_assessment.in?(
           Counterparties::IdentityMatcher::LOW_RISK_KEYS
         )
        return true
      end

      good_funds_transfers.count >= XFER_MIN_COUNT
    end

    def good_funds_transfers
      Transfer
        .where(from: counterparty, status: 'sent')
        .where(
          'transaction_appeared_at <= ?',
          BankingDaysFrom.new(
            from: Date.today,
            days_to_add: XFER_DAYS_AGO,
            historical: true
          ).calculate
        )
    end
  end
end

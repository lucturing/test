module Counterparties
  class RiskUpdater
    XFER_MIN_COUNT = 3
    XFER_DAYS_AGO = -10

    attr_reader :counterparty

    delegate :zeta_identity_assessment, :risk_score, to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def process
      return true if risk_score == Counterparty::LOW_RISK_SCORE
      if should_reduce_risk?
        counterparty.update_risk_score(Counterparty::LOW_RISK_SCORE)
      end
    end

    def should_reduce_risk?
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

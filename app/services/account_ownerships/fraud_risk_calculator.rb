module AccountOwnerships
  class FraudRiskCalculator
    attr_reader :user, :account
    def initialize(user:, account:)
      @user = user
      @account = account
    end

    def averages
      {
        tx_risk_last_1: txes.count >= 1 ? calculate(tx_limit: 1) : nil,
        tx_risk_last_5: txes.count >= 5 ? calculate(tx_limit: 5) : nil,
        tx_risk_last_10: txes.count >= 10 ? calculate(tx_limit: 10) : nil,
        tx_risk_last_20: txes.count >= 20 ? calculate(tx_limit: 20) : nil
      }
    end

    def calculate(tx_limit: 1)
      # Last X card transactions for a user across all cards they own, average
      (
        txes
          .limit(tx_limit)
          .map { |tx| tx.trace.fraud_risk_score }
          .compact
          .sum / tx_limit.to_f
      ).round
    end

    private

    def txes
      account
        .trans
        .real
        .from_card
        .where(card: user.cards)
        .not_archived
        .joins(:trace)
        .where.not(traces: { fraud_risk_score: nil })
        .order(occurred_at: :desc)
    end
  end
end

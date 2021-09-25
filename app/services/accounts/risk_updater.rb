module Accounts
  class RiskUpdater
    LOWEST_RISK = 'min'
    STANDARD_RISK = 'standard'
    REASSESSMENT_SCORES = [STANDARD_RISK]

    class << self
      def enqueue
        accounts = Account.where(risk_score: REASSESSMENT_SCORES)
        accounts.find_each do |account|
          Accounts::RiskUpdaterJob.perform_later(id: account.id)
        end
        SystemLog.create(
          context: 'info',
          event: 'account_risk_assessment_enqueued',
          message: "Risk assessments enqueued for #{accounts.count} accounts"
        )
      end
    end

    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      return if account.risk_score == 'min'

      assessment = RiskEvaluator.new(account: account).process
      return if assessment[:risk_score].to_s == account.risk_score

      old_score = account.risk_score
      if account.update(risk_score: assessment[:risk_score])
        SystemLog.create(
          context: 'info',
          event: 'account_risk_score_updated',
          message:
            "Risk changed from #{old_score} to #{assessment[:risk_score]}",
          data: assessment,
          object: account
        )
      end
    end
  end
end

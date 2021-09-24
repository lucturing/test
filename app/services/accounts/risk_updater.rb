module Accounts
  class RiskUpdater

    class << self
      def enqueue_risk_updaters
        accounts = Account.where(risk_score: 'standard')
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
      return if assessment[:risk_score] == account.risk_score

      old_score = account.risk_score
      if account.update(risk_score: asessment[:risk_score])
        SystemLog.create(
          context: 'info',
          event: 'account_risk_score_updated',
          message: "Risk changed from #{old_score} to #{asessment[:risk_score]}",
          data: asessment,
          source: account
        )
    end
  end
end

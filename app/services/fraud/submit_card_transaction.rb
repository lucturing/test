module Fraud
  class SubmitCardTransaction
    attr_reader :tx
    def initialize(tx:)
      @tx = tx
    end

    def process
      return false unless tx.present?

      tran_events.hold.each do |event|
        Fraud::AssessTransactionRisk.new(tran_event: event).process
      end

      tran_events.release.each do |event|
        Fraud::SubmitClearanceFeedback.new(tran_event: event).process
      end
    end

    private

    def tran_events
      tx.tran_events.fraud_sync_eligible
    end
  end
end

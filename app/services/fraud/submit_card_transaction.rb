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
        Fraud::SubmitCardTxFeedback.new(tran_event: event).process
      end
    end

    private

    def tran_events
      # Sardine API handles duplicates fine so race conditions are no problem
      tx.tran_events.fraud_sync_eligible
    end
  end
end

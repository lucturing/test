module Fraud
  class SubmitCardTransaction
    attr_reader :tx
    def initialize(tx:)
      @tx = tx
    end

    def process
      return true # disabled 1/5/2023

      # @anna this fails constantly on preprod and is choking things up
      return true if ENV['SERVER_ENV'] == 'preprod'
      return false unless tx.present?

      hold_results =
        tran_events.hold.map do |event|
          Fraud::AssessTransactionRisk.new(tran_event: event).process
        end

      release_results =
        tran_events.release.map do |event|
          Fraud::SubmitClearanceFeedback.new(tran_event: event).process
        end

      tran_events.all? { |te| te.reload.sardine_synced_at.present? }
    end

    private

    def tran_events
      tx.tran_events.fraud_sync_eligible
    end
  end
end

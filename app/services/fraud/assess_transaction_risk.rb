module Fraud
  class AssessTransactionRisk
    attr_reader :tx

    def initialize(tx:)
      @tx = tx
    end

    def eligible?
      # TX has a hold from an attempted card purchase
      tx.external_trace_id.present? && tran_event.present?
    end

    def process
      return false unless eligible?

      if response.success?
        tran_event.update!(sardine_synced_at: Time.current)
        RiskDatum.create(source: tx, result: response.to_h, system: 'sardine')
      else
        ErrorLog.create!(
          location: "#{self.class}#process",
          message:
            "Unable to retrieve risk assessment from Sardine API for TX ##{tx.id}.",
          source: tx,
          data: response.to_h
        )
      end
    end

    private

    def response
      @response ||=
        risk_api.submit_transaction_data(
          params: {
            session_key: SecureRandom.uuid,
            user_id: (tx.owner_id || tx.account.primary_user.id),
            transaction_id: tx.external_trace_id,
            amount: (tx.amount_in_cents / 100.0).to_s,
            merchant_id: merchant&.external_id,
            merchant_category_code: merchant&.mcc,
            merchant_name: merchant&.name
          }
        )
    end

    def merchant
      @merchant ||= tx.card_event&.merchant
    end

    def tran_event
      @tran_event ||= tx.tran_events.hold.fraud_sync_eligible.first
    end

    def risk_api
      Vault::Client.new(context: nil).sardine_risk_api
    end
  end
end

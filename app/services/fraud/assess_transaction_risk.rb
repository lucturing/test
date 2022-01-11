module Fraud
  class AssessTransactionRisk
    attr_reader :tran_event

    def initialize(tran_event:)
      @tran_event = tran_event
    end

    def eligible?
      # TX has a hold from an attempted card purchase
      tx&.external_trace_id.present? && tran_event.hold? &&
        tran_event.present? && card_id.present?
    end

    def process
      return false unless eligible?
      if response.success?
        tran_event.update!(sardine_synced_at: Time.current)
        RiskDatum.create(
          source: tx,
          result: response.data&.to_h,
          system: 'sardine'
        )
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
            card_id: card_id,
            transaction_id: tx.external_trace_id,
            amount: tx.amount_in_cents / 100.0,
            merchant_id: merchant&.external_id,
            merchant_category_code: merchant&.mcc,
            merchant_name: merchant&.name
          }
        )
    end

    def card_id
      @card_id ||= tx.card_event&.external_card_id
    end

    def merchant
      @merchant ||= tx.card_event&.merchant
    end

    def tx
      @tx ||= tran_event.tran
    end

    def risk_api
      Vault::Client.new(context: nil).sardine_risk_api
    end
  end
end

module Fraud
  class AssessTransactionRisk
    attr_reader :tran_event

    def initialize(tran_event:)
      @tran_event = tran_event
    end

    def eligible?
      return false # disabled 1/5/2023

      # TX has a hold from an attempted card purchase
      # Card ID is required for Sardine submission
      tran_event&.hold? && tx&.external_trace_id.present? &&
        tx.card_id.present? && !tx.amount_in_cents.zero?
    end

    def process
      # No need to retry if we're intentionally skipping
      if !eligible?
        tran_event.update(sardine_synced_at: Time.current)
        return true
      end

      # sardine doesnt accept transactions w/o an mcc so retry
      # as one eventually shows up
      return false unless merchant&.mcc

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

        false
      end
    end

    private

    def response
      @response ||=
        risk_api.submit_transaction_data(
          params: {
            session_key: SecureRandom.uuid,
            user_id: (tx.owner_id || tx.account.primary_user.id),
            card_id: tx.card_id,
            transaction_id: tx.external_trace_id,
            amount: tx.amount_in_cents / 100.0,
            merchant_id: merchant&.external_id,
            merchant_category_code: merchant&.mcc,
            merchant_name: merchant&.name
          }
        )
    end

    def card_events
      @card_events ||=
        if tx.card_events.present?
          tx.card_events
        else
          CardEvent.where(trace_id: tx.external_trace_id)
        end
    end

    def merchant
      @merchant ||= card_events.map(&:merchant).compact.first
    end

    def tx
      @tx ||= tran_event.tran
    end

    def risk_api
      Vault::Client.new(context: nil).sardine_risk_api
    end
  end
end

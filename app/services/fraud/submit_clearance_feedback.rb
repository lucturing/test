module Fraud
  class SubmitClearanceFeedback
    attr_reader :tran_event

    def initialize(tran_event:)
      @tran_event = tran_event
    end

    def eligible?
      return false # disabled for all 1/5/2023

      # TX is a hold release from a prior auth
      tran_event&.release? && tx&.external_trace_id.present?
    end

    def process
      return false unless eligible?

      if response.success?
        tran_event.update!(sardine_synced_at: Time.current)
      else
        unless response.success?
          ErrorLog.create!(
            location: "#{self.class}#process",
            message: "Unable to submit TX ##{tx.id} data to Sardine API.",
            source: tx,
            data: response&.data&.to_h
          )
          return false
        end
      end
    end

    private

    def response
      @response ||= feedback_api.card_tx_posted(params: params)
    end

    def params
      {
        session_key: SecureRandom.uuid,
        user_id: user.id,
        transaction_id: tx.external_trace_id,
        created_at: tx.created_at,
        tx_created_at: tran_event.created_at
      }
    end

    def tx
      @tx ||= tran_event.tran
    end

    def feedback_api
      Vault::Client.new(context: nil).sardine_feedback_api
    end
    def user
      @user ||= tx.owner || tx.account.primary_user
    end
  end
end

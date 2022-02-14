module Fraud
  class SubmitTransferFeedback
    attr_reader :transfer, :chargeback
    def initialize(transfer:, chargeback: false)
      @transfer = transfer
      @chargeback = chargeback
    end

    def process
      return false unless transfer.present?

      response =
        if chargeback
          feedback_api.transfer_chargeback(params: params)
        else
          feedback_api.transfer_posted(params: params)
        end

      unless response.success?
        ErrorLog.create!(
          location: "#{self.class}#process",
          message: 'Unable to submit transfer data to Sardine API.',
          source: transfer,
          data: response.to_h
        )
        return false
      end

      true
    end

    private

    def feedback_api
      Vault::Client.new(context: nil).sardine_feedback_api
    end

    def params
      {
        session_key: SecureRandom.uuid,
        user_id: user.id,
        transaction_id: transfer.id,
        created_at: transfer.created_at,
        tx_created_at:
          transfer.trans.maximum(:created_at) || transfer.updated_at,
        r_code: transfer.tp_error
      }
    end

    def user
      @user ||= transfer.creator
    end
  end
end

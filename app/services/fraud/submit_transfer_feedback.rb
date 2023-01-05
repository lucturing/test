module Fraud
  class SubmitTransferFeedback
    attr_reader :transfer, :chargeback, :canceled
    def initialize(transfer:, chargeback: false, canceled: false)
      @transfer = transfer
      @chargeback = chargeback
      @canceled = canceled
    end

    def process
      return true # disabled 1/5/2023
      return false unless transfer.present?

      response =
        if chargeback
          feedback_api.transfer_chargeback(params: params)
        elsif canceled
          feedback_api.transfer_canceled(params: params)
        else
          feedback_api.transfer_posted(params: params)
        end

      unless response.success?
        if ENV['SERVER_ENV'] != 'preprod'
          ErrorLog.create!(
            location: "#{self.class}#process",
            message: 'Unable to submit transfer data to Sardine API.',
            source: transfer,
            data: response.to_h
          )
        end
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
        tx_created_at: feedback_timestamp,
        r_code: transfer.tp_error
      }
    end

    def feedback_timestamp
      if canceled
        transfer.canceled_at || Time.current
      else
        transfer.trans.maximum(:created_at) || transfer.updated_at
      end
    end

    def user
      @user ||= transfer.creator
    end
  end
end

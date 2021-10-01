module Fraud
  class SubmitTransaction
    attr_reader :tran
    def initialize(tran:)
      @tran = tran
    end

    def process
      return false unless transfer.present?
      response = feedback_api.transfer_posted(params: params)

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
        transaction_id: transfer.tp_id,
        created_at: transfer.created_at,
        tx_created_at: tran.created_at
      }
    end

    def user
      @user ||= transfer.creator
    end

    def transfer
      @transfer ||= tran.transfer
    end
  end
end

module Fraud
  class SubmitTransaction
    attr_reader :tran
    def initialize(tran:)
      @tran = tran
    end

    def process
      return false unless transfer.present?
      return false if from_info.nil? || to_info.nil?
      response = customer_api.submit_transaction_data(params: params)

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

    def customer_api
      Vault::Client.new(context: nil).sardine_customer_api
    end

    def params
      {
        session_key: user.universal_id, # 👾
        created_at: user.created_at,
        user_id: user.id,
        transaction_id: tran.tp_id,
        amount_in_cents: tran.amount_in_cents,
        from_account_number: from_info.account_number,
        from_routing_number: from_info.routing_number,
        from_account_type:
          Fraud::AccountTypes.coerce(transfer.from.account_type),
        to_account_number: to_info.account_number,
        to_routing_number: to_info.routing_number,
        to_account_type: Fraud::AccountTypes.coerce(transfer.to.account_type)
      }
    end

    def user
      @user ||= transfer.creator
    end

    def transfer
      @transfer ||= tran.transfer
    end

    def from_info
      @from_info ||= account_info(transfer.from)
    end

    def to_info
      @to_info ||= account_info(transfer.to)
    end

    def account_info(participant)
      if participant.is_a? Account
        OpenStruct.new(
          account_number: participant.account_number,
          routing_number: participant.routing_number
        )
      elsif participant.is_a?(Counterparty)
        tp_data(participant)
      end
    end

    def tp_data(counterparty)
      external_key =
        counterparty.external_key_for(client: transfer.account.bank_client)
      return unless external_key.present?

      tp_response =
        transfer.vault_client.counterparty_api.get(id: external_key.token)

      if tp_response.data&.ach.blank?
        ErrorLog.create!(
          location: "#{self.class}#account_info",
          message:
            'Unable to retrieve counterparty information from Treasury Prime.',
          source: counterparty,
          data: tp_response.to_h
        )
        return nil
      end

      OpenStruct.new(
        account_number: tp_response.data.ach['account_number'],
        routing_number: tp_response.data.ach['routing_number']
      )
    end
  end
end

module Fraud
  class CreateRiskAssessment
    attr_reader :transfer

    def initialize(transfer:)
      @transfer = transfer
    end

    def process
      unless transfer.direction == 'debit' &&
               transfer.from.is_a?(Counterparty) &&
               transfer.from.payment_method == 'ach'
        return false
      end

      return false unless counterparty_info.present?

      if response.success?
        RiskDatum.create(
          source: transfer,
          result: response.to_h,
          system: 'sardine'
        )
      else
        ErrorLog.create!(
          location: "#{self.class}#process",
          message: 'Unable to retrieve risk assessment from Sardine API.',
          source: transfer,
          data: response.to_h
        )
      end
    end

    private

    def reasons
      response.data[:bank][:reasonCodes]&.map do |code|
        Fraud::BankCodes.explanation(code)
      end
    end

    def response
      @response ||=
        customer_api.submit_transaction_data(
          params: {
            session_key: user.universal_id, # 👾
            user_id: user.id,
            created_at: transfer.created_at,
            transaction_id: transfer.tp_id,
            amount_in_cents: transfer.amount_in_cents,
            from_account_number: counterparty_info.account_number,
            from_routing_number: counterparty_info.routing_number,
            from_account_type:
              Fraud::AccountTypes.coerce(counterparty.account_type),
            to_account_number: account.account_number,
            to_routing_number: account.routing_number,
            to_account_type: Fraud::AccountTypes.coerce(account.account_type)
          }
        )
    end

    def user
      @user ||= transfer.creator
    end

    def customer_api
      Vault::Client.new(context: nil).sardine_customer_api
    end

    def account
      @account ||= transfer.account
    end

    def counterparty
      @counterparty ||= transfer.from
    end

    def external_key
      @external_key ||=
        counterparty.external_key_for(client: transfer.account.bank_client)
    end

    def counterparty_info
      @counterparty_info ||=
        begin
          tp_response =
            transfer.vault_client.counterparty_api.get(id: external_key.token)

          if tp_response.data&.ach.blank?
            ErrorLog.create!(
              location: "#{self.class}#counterparty_info",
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
end

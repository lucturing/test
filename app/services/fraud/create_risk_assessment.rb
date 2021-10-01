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

      return false unless account_info.present?

      if response.success?
        transfer.risk_assessments.create!(
          nsf_score: response.data[:bank][:nsfScore],
          reason: reasons.to_sentence,
          reason_codes: response.data[:bank][:reasonCodes]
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
        risk_api.get(
          params: {
            session_key: user.universal_id,
            user_id: user.id.to_s,
            account_number: account_info&.account_number,
            routing_number: account_info&.routing_number,
            account_type: Fraud::AccountTypes.coerce(counterparty.account_type),
            transfer_type: 'ACH',
            account_external_id: external_key.token,
            account_external_id_source: external_key.scope,
            transfer_amount: transfer.amount_in_cents,
            transfer_created_at: transfer.created_at
          }
        )
    end

    def user
      @user ||= transfer.creator
    end

    def risk_api
      Vault::Client.new(context: nil).sardine_risk_api
    end

    def counterparty
      @counterparty ||= transfer.from
    end

    def external_key
      @external_key ||=
        counterparty.external_key_for(client: transfer.account.bank_client)
    end

    def account_info
      @account_info ||=
        begin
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
end

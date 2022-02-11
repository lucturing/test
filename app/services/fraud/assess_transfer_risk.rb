module Fraud
  class AssessTransferRisk
    attr_reader :transfer

    delegate :creator, :account, :from, to: :transfer
    alias_method :counterparty, :from

    def initialize(transfer:)
      @transfer = transfer
    end

    def eligible?
      transfer.direction == 'debit' && transfer.from.is_a?(Counterparty) &&
        transfer.from.payment_method == 'ach' && transfer.status != 'canceled'
    end

    def process
      unless eligible? && counterparty_info.present? && external_key
        return false
      end

      if response.success?
        RiskDatum.create(
          source: transfer,
          result: response.data&.to_h,
          system: 'sardine'
        )
        transfer.update(fraud_risk_status: response.data.level)
      else
        ErrorLog.create!(
          location: "#{self.class}#process",
          message: 'Unable to retrieve risk assessment from Sardine API.',
          source: transfer,
          data: response.to_h
        )
      end
    end

    def response
      @response ||=
        customer_api.submit_transaction_data(
          params: {
            session_key: SecureRandom.uuid,
            user_id: creator.id,
            tin: creator.profile.ssn_token,
            first_name: creator.profile.legal_first_name || creator.first_name,
            last_name: creator.last_name,
            date_of_birth: creator.profile.date_of_birth,
            street1: creator.profile.street_address_1,
            street2: creator.profile.street_address_2,
            city: creator.profile.city,
            state_abbrev: creator.profile.state,
            zipcode: creator.profile.zipcode,
            email_verified?: false,
            email: creator.email,
            phone_number: "+1#{creator.phone_number.gsub(/\D+/i, '')}",
            phone_verified?: false,
            created_at: transfer.created_at,
            transaction_id: transfer.id,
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

    def customer_api
      Vault::Client.new(context: nil).sardine_customer_api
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

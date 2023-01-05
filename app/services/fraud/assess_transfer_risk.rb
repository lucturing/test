module Fraud
  class AssessTransferRisk
    attr_reader :transfer

    delegate :creator, :account, :from, to: :transfer
    alias_method :counterparty, :from

    def initialize(transfer:)
      @transfer = transfer
    end

    def eligible?
      return false # disabled 1/5/2023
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
            amount_in_cents: transfer.amount_in_cents,
            city: creator.profile.city,
            created_at: transfer.created_at,
            date_of_birth: creator.profile.date_of_birth,
            email_verified?: false,
            email: creator.email,
            first_name: creator.profile.legal_first_name || creator.first_name,
            from_account_balance: counterparty.last_current_balance,
            from_account_id_source: 'plaid',
            from_account_id: counterparty.plaid_account_id,
            from_account_number: counterparty_info.account_number,
            from_account_type:
              Fraud::AccountTypes.coerce(counterparty.account_type),
            from_routing_number: counterparty_info.routing_number,
            last_name: creator.last_name,
            mailing_city: mailing_address.city,
            mailing_state_abbrev: mailing_address.state,
            mailing_street1: mailing_address.street_line_1,
            mailing_street2: mailing_address.street_line_2,
            mailing_zipcode: mailing_address.postal_code,
            phone_number: "+1#{creator.phone_number.gsub(/\D+/i, '')}",
            phone_verified?: false,
            session_key: SecureRandom.uuid,
            state_abbrev: creator.profile.state,
            street1: creator.profile.street_address_1,
            street2: creator.profile.street_address_2,
            tin: creator.profile.ssn_token,
            to_account_balance: account.last_current_balance,
            to_account_id_source: 'zeta',
            to_account_id: account.id,
            to_account_number: account.account_number,
            to_account_type: Fraud::AccountTypes.coerce(account.account_type),
            to_routing_number: account.routing_number,
            transaction_id: transfer.id,
            user_id: creator.id,
            zipcode: creator.profile.zipcode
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

    def address
      @address ||= creator.profile.address
    end

    def mailing_address
      @mailing_address ||= creator.profile.mailing_address
    end
  end
end

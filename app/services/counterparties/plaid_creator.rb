module Counterparties
  class PlaidCreator
    attr_reader :params, :user, :counterparties

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @counterparties = []
      raise Exception.new('User must be present') unless user.present?
    end

    def handled?
      counterparties.present?
    end

    def process
      wr = WebhookRecord.create(source: 'plaid', params: params)
      @counterparties =
        (params.accounts || [])
          .map do |data|
            plaid_id = OpenStruct.new(data).id
            existing = Counterparty.find_by(plaid_account_id: plaid_id)
            existing ? update(existing: existing, data: data) : create(data)
          end
          .select(&:persisted?)
      wr.update(processed_at: Time.now.utc)
      counterparties
    end

    def create(data)
      d = OpenStruct.new(data)
      institution = OpenStruct.new(params.institution)
      cp =
        Counterparty.create(
          name: d.name,
          account_type: d.subtype,
          mask: d.mask,
          name_on_account: '',
          creator: user,
          plaid_institution_name: institution.name,
          plaid_institution_id: institution.institution_id,
          plaid_verification_status: d.verification_status,
          plaid_public_token: access_token.present? ? nil : params.public_token,
          plaid_access_token: access_token,
          plaid_account_id: d.id,
          plaid_client: Counterparty::DEFAULT_PLAID_CLIENT
        )
      AccessibleCounterparty.create(
        user: user,
        counterparty: cp,
        added_by_id: user.id
      )
      response =
        PlaidApi::Base
          .new(keyset: cp.plaid_client)
          .webhook_api
          .update(access_token, ENV.fetch('PLAID_CALLBACK_URL'))
      cp.update(plaid_webhook_id: response['item']['item_id'])

      Counterparties::PlaidTransactionSyncJob.perform_later(id: cp.id)

      if cp.plaid_verification_status.nil?
        # might be authed, try and get creds
        attempt_treasury_sync(cp)
      end

      HiddenTemple::Counterparty.new(counterparty: cp).upsert
      cp
    end

    def update(existing:, data:)
      d = OpenStruct.new(data)
      return unless existing.plaid_account_id == d.id

      if d.verification_status.present?
        existing.update(plaid_verification_status: d.verification_status)
      end

      update_response =
        PlaidApi::Auth
          .new(keyset: existing.plaid_client)
          .data_for(
            access_token: existing.plaid_access_token,
            account_id: existing.plaid_account_id
          )
      if update_response && update_response&.verification_status
        existing.update(
          plaid_verification_status: update_response.verification_status
        )
      end

      attempt_treasury_sync(existing)
      existing
    end

    def access_token
      @access_token ||=
        PlaidApi::TokenExchanger
          .new(keyset: Counterparty::DEFAULT_PLAID_CLIENT)
          .exchange_public_token(public_token: params.public_token)
    rescue Plaid::InvalidRequestError => e
      if e.error_message != 'public_token must be a non-empty string'
        Raven.capture_message(e.message)
      end
      nil
    end

    def attempt_treasury_sync(cp)
      ach_data =
        PlaidApi::Auth
          .new(keyset: cp.plaid_client)
          .ach_data_for_counterparty(counterparty: cp)
      return unless ach_data

      Bank.all.map do |bank|
        if cp.external_key_for(
             scope: ExternalKey::DEFAULT_SCOPE,
             client: bank.bank_client
           ).present?
          next
        end
        response =
          bank
            .vault_client
            .counterparty_api
            .create(
              payment_method: cp.payment_method,
              name_on_account: user.full_name,
              account_number: ach_data['account'],
              routing_number: ach_data['routing'],
              account_type: cp.account_type
            )
            &.data

        if response&.id.present?
          cp.external_keys.create(
            scope: ExternalKey::DEFAULT_SCOPE,
            client: bank.bank_client,
            token: response.id
          )
        end
      end
      if cp.plaid_data_first_load_at.present? && cp.external_keys.present?
        Fraud::CounterpartySyncJob.perform_later(id: cp.id)
      end

      cp.update(plaid_verification_status: 'verified')
    end
  end
end

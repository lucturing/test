module PlaidApi
  class LinkCounterpartyHandler < Base
    attr_reader :params, :user, :account, :counterparties

    def initialize(params:, user:, account: nil)
      @params = OpenStruct.new(params)
      @user = user
      @account =
        if account
          user.accounts.find_by(id: account.id) || user.main_account
        else
          user.main_account
        end
      @counterparties = []
      raise Exception.new('User must be present') unless user.present?
    end

    def handled?
      counterparties.present?
    end

    def process
      wr = WebhookRecord.create(source: 'plaid', params: params)
      @counterparties =
        (params.accounts || []).map do |data|
          plaid_id = OpenStruct.new(data).id
          existing = Counterparty.find_by(plaid_account_id: plaid_id)
          existing ? update(existing: existing, data: data) : create(data)
        end.select(&:persisted?)
      wr.update(processed_at: Time.now.utc)
      counterparties
    end

    def create(data)
      d = OpenStruct.new(data)
      institution = OpenStruct.new(params.institution)
      cp =
        Counterparty.create(
          account: account,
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
          plaid_account_id: d.id
        )
      AccessibleCounterparty.create(
        user: user, counterparty: cp, added_by_id: user.id
      )
      response =
        webhook_api.update(access_token, ENV.fetch('PLAID_CALLBACK_URL'))
      cp.update(plaid_webhook_id: response['item']['item_id'])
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
        PlaidApi::Auth.new.data_for(
          access_token: existing.plaid_access_token,
          account_id: existing.plaid_account_id
        )
      if update_response && update_response&.verification_status
        existing.update(
          plaid_verification_status: update_response.verification_status
        )
      end

      attempt_treasury_sync(existing) unless existing.tp_id.present?

      if existing.reload.tp_id && !existing.auth_passed?
        existing.update(plaid_verification_status: 'verified')
      end

      existing
    end

    def access_token
      @access_token ||=
        TokenExchanger.new.exchange_public_token(
          public_token: params.public_token
        )
    rescue Plaid::InvalidRequestError => e
      if e.error_message != 'public_token must be a non-empty string'
        Raven.capture_message(e.message)
      end
      nil
    end

    def attempt_treasury_sync(cp)
      ach_data = PlaidApi::Auth.new.ach_data_for_counterparty(counterparty: cp)

      if ach_data
        response =
          cp.vault_client.counterparty_api.create(
            name_on_account: user.full_name,
            account_number: ach_data['account'],
            routing_number: ach_data['routing'],
            account_type: cp.account_type
          )&.data

        if response && response.id
          cp.update(tp_id: response.id, plaid_verification_status: 'verified')
        end
      end
    end
  end
end

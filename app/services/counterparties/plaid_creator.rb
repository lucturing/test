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
          .compact
          .select(&:persisted?)
      wr.update(processed_at: Time.current)

      counterparties.map do |cp|
        Counterparties::IdentityUpdaterJob.perform_later(id: cp.id)
      end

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
          plaid_client: Counterparty::DEFAULT_PLAID_CLIENT,
          risk_score: Counterparty::DEFAULT_RISK_SCORE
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

      # Disabling
      # Counterparties::PlaidTransactionSyncJob.perform_later(id: cp.id)

      if cp.plaid_verification_status.nil?
        # might be authed, try and get creds
        attempt_treasury_sync(cp)
      end

      if cp.plaid_verification_status == Counterparty::MANUAL_VERIFICATION_KEY
        Counterparties::ManualVerificationReminderJob
          .set(
            wait_until:
              (
                BankingDaysFrom
                  .new(from: Time.current, days_to_add: 1)
                  .calculate
                  .beginning_of_day + 5.hours
              )
          )
          .perform_later(id: cp.id)
      end

      HiddenTemple::Counterparty.new(counterparty: cp).upsert
      cp
    end

    def update(existing:, data:)
      d = OpenStruct.new(data)
      unless existing.plaid_access_token.present? &&
               existing.plaid_account_id == d.id
        return
      end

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
    rescue Plaid::InvalidRequestError,
           Plaid::PlaidError,
           Plaid::PlaidAPIError => e
      if e.error_message == 'public_token must be a non-empty string'
        nil
      elsif e.error_message.to_s.include?(
            'blocked due to a previous ACH return'
          )
        nil
      else
        Raven.capture_message(e.message)
      end
      nil
    end

    def attempt_treasury_sync(cp)
      ach_data =
        PlaidApi::Auth
          .new(keyset: cp.plaid_client)
          .ach_data_for_counterparty(counterparty: cp)
      return unless ach_data['account'].present? && ach_data['routing'].present?

      Counterparties::TpEnroller.new(counterparty: cp, ach_data: ach_data)
        .process
    end
  end
end

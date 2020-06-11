module PlaidApi
  class LinkCounterpartyHandler < Base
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
      @counterparties =
        (params.accounts || []).map { |data| create(data) }.select(&:persisted?)
      make_counterparties_accessible
      enroll_in_webhooks
      counterparties
    end

    def create(data)
      d = OpenStruct.new(data)
      institution = OpenStruct.new(params.institution)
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
        plaid_account_id: d.id
      )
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

    private

    def make_counterparties_accessible
      counterparties.map do |cp|
        AccessibleCounterparty.create(
          user: user, counterparty: cp, added_by_id: user.id
        )
      end
    end

    def enroll_in_webhooks
      counterparties.map do |cp|
        response =
          webhook_api.update(access_token, ENV.fetch('PLAID_CALLBACK_URL'))
        cp.update(plaid_webhook_id: response['item']['item_id'])
      end
    end
  end
end

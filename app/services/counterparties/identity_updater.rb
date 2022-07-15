module Counterparties
  class IdentityUpdater
    attr_reader :counterparty

    delegate :tp_id,
             :plaid_access_token,
             :linked?,
             :plaid_client,
             :plaid_account_id,
             :plaid_identity_owners,
             to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def plaid_raw
      PlaidApi::Identity.new(token: plaid_access_token, keyset: plaid_client)
        .fetch
    rescue *PlaidApi::Base::RESCUABLE
      []
    end

    def identity_data
      @identity_data ||=
        plaid_raw.select { |d| d.account_id == plaid_account_id }.first
    end

    def process
      return false unless plaid_access_token.present? && linked?
      return false unless identity_data.present?

      identity_data.owners.map do |owner|
        existing = plaid_identity_owners.find_by(names: owner.names.join(', '))
        if existing
          existing.update(
            emails: owner.emails.map { |e| e.data }.join(', '),
            phone_numbers: owner.phone_numbers.map { |e| e.data }.join(', ')
          )
        else
          plaid_identity_owners.create(
            names: owner.names.join(', '),
            emails: owner.emails.map { |e| e.data }.join(', '),
            phone_numbers: owner.phone_numbers.map { |e| e.data }.join(', ')
          )
        end
      end
      if counterparty.plaid_identity_owners.present?
        IdentityMatcher.new(counterparty: counterparty).process
      end
      Counterparties::RiskUpdater.new(counterparty: counterparty.reload).process
    end

    def plaid_user_names
      identity_data.owners.map { |owner| owner.names }.join(', ')
    end
  end
end

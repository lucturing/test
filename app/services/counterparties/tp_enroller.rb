module Counterparties
  class TpEnroller
    attr_reader :counterparty, :ach_data

    def initialize(counterparty:, ach_data:)
      @counterparty = counterparty
      @ach_data = ach_data
    end

    def process
      unless counterparty.name_on_account.present?
        usable_name = counterparty.creator.full_name.gsub(/[^0-9a-z ]/i, '')

        if !usable_name.present? && ENV['SERVER_ENV'] != 'production'
          usable_name = counterparty.creator.email
        end

        counterparty.update(name_on_account: usable_name)
      end
      Counterparties::IdentityUpdaterJob.perform_later(id: counterparty.id)

      Bank.active.map do |bank|
        if counterparty.external_key_for(
             scope: ExternalKey::DEFAULT_SCOPE,
             client: bank.bank_client
           ).present?
          next
        end

        if is_blacklisted?(
             account_number: ach_data['account'],
             routing_number: ach_data['routing']
           )
          counterparty.blacklist(
            account_num: ach_data['account'],
            routing_num: ach_data['routing']
          )
        end

        response =
          bank
            .vault_client
            .counterparty_api
            .create(
              payment_method: counterparty.payment_method,
              name_on_account: counterparty.name_on_account,
              account_number: ach_data['account'],
              routing_number: ach_data['routing'],
              account_type: counterparty.account_type
            )
            &.data

        if response&.id.present?
          counterparty.external_keys.create!(
            client: bank.bank_client,
            scope: ExternalKey::DEFAULT_SCOPE,
            token: response['id'],
            source: counterparty
          )
        else
          unless ENV['SERVER_ENV'] == 'preprod'
            Raven.capture_message(
              "Counterparty ##{counterparty.id} could not be TP Enrolled",
              extra: response.to_h
            )
          end
          next
        end
      end

      if counterparty.plaid_data_first_load_at.present? &&
           counterparty.external_keys.present? && counterparty.plaid?
        Fraud::CounterpartySyncJob.perform_later(id: counterparty.id)
      end

      unless counterparty.external_keys.count == Bank.count
        Counterparties::AchUpdaterJob.perform_later(
          counterparty_id: counterparty.id
        )
      end

      counterparty.update(plaid_verification_status: 'verified')
      counterparty.process_holds
      return true
    end

    def is_blacklisted?(account_number, routing_number)
      encryptor = Fraud::DeterministicHash.new(value: account_number.to_s)
      encrypted_account_number = encryptor.hashed_value

      counterparty_is_blacklisted =
        Counterparty
          .where(
            encrypted_account_number: encrypted_account_number,
            cached_routing_number: routing_number
          )
          .where.not(blacklisted_at: nil)
          .exists?
    end
  end
end

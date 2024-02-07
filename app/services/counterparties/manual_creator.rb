module Counterparties
  class ManualCreator
    attr_reader :params, :user, :errors

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @errors = []
    end

    def counterparty
      @counterparty ||=
        Counterparty.new(
          account_id:
            if params.context == Counterparty.contexts[:internal]
              params.account_id
            else
              nil
            end,
          tokenized_card_number: params.tokenized_card_number,
          tokenized_card_security_code: params.tokenized_card_security_code,
          risk_score:
            if params.context == Counterparty.contexts[:internal]
              Counterparty::LOW_RISK_SCORE
            else
              Counterparty::HIGH_RISK_SCORE
            end,
          payment_method: params.payment_method,
          creator: user,
          name: params.name.strip,
          email: params.email,
          name_on_account: params.name.strip,
          context: params.context,
          mask:
            if params.mask.present?
              params.mask
            else
              params.account_number.to_s.last(4).presence
            end,
          cached_routing_number: params.routing_number,
          encrypted_account_number:
            if params.account_number.present?
              Fraud::DeterministicHash.new(value: params.account_number)
                .hashed_value
            else
              nil
            end,
          account_type:
            if params.payment_method == 'check'
              'not applicable'
            else
              params.account_type
            end,
          bank_name: params.bank_name,
          bank_street_line_1: bank_address.street_line_1,
          bank_street_line_2: bank_address.street_line_2,
          bank_city: bank_address.city,
          bank_state: bank_address.state,
          bank_postal_code: bank_address.postal_code,
          street_line_1: account_address.street_line_1,
          street_line_2: account_address.street_line_2,
          city: account_address.city,
          state: account_address.state,
          postal_code: account_address.postal_code,
          astra_id: params.astra_id,
          astra_push_enabled: params.astra_push_enabled,
          astra_pull_enabled: params.astra_pull_enabled,
          astra_status: params.astra_status,
          expiration_date: params.expiration_date,
          astra_address_verified: params.astra_address_verified,
          astra_interchange_category: params.astra_interchange_category,
          astra_removed: params.astra_removed
        )
    end

    def validate
      if params.payment_method == 'check'
        unless params.name.present?
          @errors << {
            'name' =>
              'Please enter the name of the person or company you are paying.'
          }
        end
        unless account_address.usable? && account_address.valid?
          @errors << { 'address' => 'Please enter a complete, valid address.' }
        end
        return
      end

      unless params.payment_method == 'card'
        unless params.account_number.to_s.present?
          @errors << { 'account_number' => 'Please enter an account number.' }
        end

        if params.routing_number.to_s.empty?
          @errors << { 'routing_number' => 'Please enter a routing number.' }
        elsif params.routing_number.to_s.length != 9
          @errors << {
            'routing_number' =>
              'Your routing number must be a 9 digit number provided by your bank.'
          }
        end
      end

      if params.email &&
           params.email.match(URI::MailTo::EMAIL_REGEXP).to_s != params.email
        @errors << { 'email' => 'Email must be valid' }
      end
    end

    def process
      validate
      return false if errors.present?

      counterparty.save
      unless counterparty.persisted?
        @errors << counterparty.errors.messages
        return false
      end

      if counterparty.context == 'paysomeone'
        counterparty.accessible_counterparties.create(
          user: counterparty.creator,
          added_by_id: counterparty.creator.id
        )
        counterparty
          .creator
          .partners
          .map do |partner|
            counterparty.accessible_counterparties.create(
              user: partner,
              added_by_id: counterparty.creator.id
            )
          end
      elsif counterparty.context == 'astra'
        counterparty.accessible_counterparties.create(
          user: counterparty.creator,
          added_by_id: counterparty.creator.id
        )
      end

      return true if counterparty.check?

      if params.routing_number.present? &&
           counterparty.cached_routing_number.blank?
        counterparty.update(cached_routing_number: params.routing_number)
      end

      # All done here for Astra cards.
      return true if counterparty.payment_method == 'card'

      # Continue this for ACH, Check and Wire
      checker =
        Fraud::CounterpartyBlacklistChecker.new(
          account_number: params.account_number.to_s,
          routing_number: params.routing_number.to_s
        )

      if checker.is_blacklisted?
        counterparty.blacklist(
          account_num: params.account_number.to_s,
          routing_num: params.routing_number.to_s
        )
      end

      Bank.active.map { |bank| create_key_for(bank) }

      if counterparty.reload.external_keys.present?
        HiddenTemple::Counterparty.new(counterparty: counterparty).upsert
        return true
      else
        counterparty.destroy
        return false
      end
    end

    def create_key_for(bank)
      begin
        counterparty
          .external_keys
          .find_or_initialize_by(
            scope: ExternalKey::DEFAULT_SCOPE,
            client: bank.bank_client
          ) do |key|
            next if key.token.present?
            response =
              bank.vault_client.counterparty_api.create(**params_for_type)&.data

            if response&.id.present?
              key.update!(token: response.id)
            else
              ErrorLog.create(
                source: user,
                data: {
                  user_id: user.id,
                  response: response
                },
                location: "#{self.class.name}#process",
                message: 'Counterparty creation failed'
              )
              @errors << {
                'name' => 'Could not be registered. Please try again later.'
              }
            end
          rescue ActiveRecord::RecordNotUnique
            return #
          end
      end
    end

    def params_for_type
      case counterparty.payment_method
      when 'ach'
        {
          payment_method: counterparty.payment_method,
          account_number: params.account_number.to_s,
          routing_number: params.routing_number.to_s,
          account_type: counterparty.account_type,
          name_on_account: counterparty.name.gsub("'", '')
        }
      when 'wire'
        {
          payment_method: counterparty.payment_method,
          account_number: params.account_number.to_s,
          routing_number: params.routing_number.to_s,
          account_address: account_address,
          bank_address: bank_address,
          bank_name: params.bank_name,
          name_on_account: counterparty.name.gsub("'", '')
        }
      when 'check'
        {
          payment_method: counterparty.payment_method,
          account_address: account_address,
          name_on_account: counterparty.name.gsub("'", '')
        }
      end
    end

    private

    def bank_address
      return OpenStruct.new unless params.bank_address.present?
      Address::Domestic.new(**params.bank_address)
    end

    def account_address
      return OpenStruct.new unless params.account_address.present?
      Address::Domestic.new(**params.account_address)
    end
  end
end

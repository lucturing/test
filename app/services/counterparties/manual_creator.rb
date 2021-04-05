module Counterparties
  class ManualCreator
    attr_reader :params, :user, :counterparty, :errors

    def initialize(params:, user:)
      @params = OpenStruct.new(params)
      @user = user
      @errors = []
      build
    end

    def build
      @counterparty =
        Counterparty.new(
          creator: user,
          name: params.name,
          name_on_account: params.name,
          context: params.context,
          mask: params.account_number.to_s.last(4),
          account_type: params.account_type
        )
    end

    def validate
      unless params.account_number.to_s.present?
        @errors << { 'account_number' => 'Account number must be valid' }
      end

      unless params.routing_number.to_s.present?
        @errors << { 'routing_number' => 'Routing number must be valid' }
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
      return false unless counterparty.persisted?

      HiddenTemple::Counterparty.new(counterparty: counterparty).upsert

      handler =
        Treasury::Counterparty.new(
          ach: {
            account_type: counterparty.account_type,
            account_number: params.account_number,
            routing_nmber: params.routing_number
          }
        )

      response = handler.create
      if response.id.present?
        counterparty.update(tp_id: response.id)
      else
        @errors <<
          { 'name' => 'Could not be registered. Please try again later.' }
        counterparty.destroy
        false
      end
    end

    def treasury_response
      handler =
        Treasury::Counterparty.new(
          ach: {
            account_type: counterparty.account_type,
            account_number: params.account_number,
            routing_nmber: params.routing_number
          }
        )
      if handler.valid_for_create?
        handler.create
      else
        return {}
      end
    end
  end
end

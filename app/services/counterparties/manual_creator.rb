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
        @errors << { 'account_number' => 'Please enter an account number.' }
      end

      unless params.routing_number.to_s.present?
        @errors << { 'routing_number' => 'Please enter a routing number.' }
      end

      if params.routing_number.to_s.length != 9
        @errors <<
          {
            'routing_number' =>
              'Your routing number must be a 9 digit number provided by your bank.'
          }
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
          name_on_account: counterparty.name,
          ach: {
            account_type: counterparty.account_type,
            account_number: params.account_number.to_s,
            routing_number: params.routing_number.to_s
          }
        )

      response = handler.create
      if response.id.present?
        counterparty.update(tp_id: response.id)
      else
        ErrorLog.create(
          source: user,
          data: { user_id: user.id, response: response },
          location: 'AccountApplications::Submitter#process',
          message: 'application_creation_failed'
        )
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

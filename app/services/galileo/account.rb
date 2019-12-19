module Galileo
  class Account < Base
    attr_reader :application, :response, :handler
    DEFAULT_LOCALE = 'en_US'

    def initialize(application:)
      @application = application.external_id.present? ? application : application.reload
    end

    def creation_params_from_app
      profile = OpenStruct.new(application.profile_snapshot)
      holder_id = application.account_holder_id
      {
        'address1' => profile.street_address_1,
        'address2' => profile.street_address_2,
        'city' => profile.city,
        'countryCode' => CountryCodeMap.lookup(profile.country).to_s,
        'dateOfBirth' => profile.date_of_birth,
        'email' => profile.email,
        'firstName' => profile.first_name,
        'id' => holder_id,
        'idType' => holder_id.present? ? CustomerIdMap.lookup(:ssn) : nil,
        'incomeSource' => profile.source_of_income,
        'lastName' => profile.last_name,
        'locale' => DEFAULT_LOCALE,
        'transactionId' => application.external_id,
        'occupation' => profile.occupation,
        'postalCode' => profile.zipcode,
        'primaryPhone' => profile.phone_number,
        'prodId' => application.product_id,
        'shipToAddress1' => profile.street_address_1,
        'shipToAddress2' => profile.street_address_2,
        'shipToCity' => profile.city,
        'shipToState' => profile.state,
        'shipToCountryCode' => CountryCodeMap.lookup(profile.country).to_s,
        'state' => profile.state,
      }.reject{ |k,v| v == nil }
    end

    def create
      if !application.valid_for_submission?
        raise Exception.new("Application #{application.id} is not ready for submission. Missing values for #{application.missing_submission_keys.join(", ")}")
      end

      @response = client.post(resource: 'createAccount', data: creation_params_from_app)

      data = response.data.response
      if data != {}
        @handler = Galileo::Handlers::CreateAccount.new(data: data, application: application)
        handler.process
      else
        response.raw_response.body
      end
    end
  end
end
module Resolvers
  class VerifyAddress < BaseResolver
    argument :street_address_one, String, required: true
    argument :city, String, required: true
    argument :state, String, required: true
    argument :zipcode, String, required: true, description: 'Zipcode for lookup'

    type Boolean, null: true

    def resolve(street_address_one:, city:, state:, zipcode:)
      return false unless current_user
      return false unless street_address_one.present?

      Address::Verifier.new(
        street_address_one: street_address_one,
        city: city,
        state: state,
        zipcode: zipcode
      ).verified?
    end
  end
end

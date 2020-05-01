module Resolvers
  class ZipcodeAutocomplete < BaseResolver
    argument :address_prefix, String, required: true, description: "Initial Street Address to be used for lookup"
     # zipcode needs to be a string for zero-prefix zips
    argument :zipcode, String, required: true, description: 'Zipcode for lookup'

    type Types::ZipcodeAutocompleteType, null: true

    def resolve(zipcode:, address_prefix:)
      return OpenStruct.new(
        city: nil,
        state: nil,
        state_abbr: nil,
        zipcode: nil
      ) unless current_user

      autocompleter = Address::Autocompleter.new(zipcode: zipcode, address_prefix: address_prefix)
      OpenStruct.new(
        city: autocompleter.city,
        state: (autocompleter.state ? ::CS.states(:us)[autocompleter.state.to_sym] : nil),
        state_abbr: autocompleter.state,
        zipcode: zipcode
      )
    end
  end
end
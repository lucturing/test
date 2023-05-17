module Resolvers
  class ZipcodeAutocomplete < BaseResolver
    argument :address_prefix,
             String,
             required: true,
             description: 'Initial Street Address to be used for lookup'

    # zipcode needs to be a string for zero-prefix zips
    argument :zipcode, String, required: true, description: 'Zipcode for lookup'

    type Types::ZipcodeAutocompleteType, null: true

    def resolve(zipcode:, address_prefix:)
      unless current_user && address_prefix.present? && zipcode.present?
        return(
          OpenStruct.new(city: nil, state: nil, state_abbr: nil, zipcode: nil)
        )
      end

      autocompleter =
        Address::Autocompleter.new(
          zipcode: zipcode,
          address_prefix: address_prefix
        )
      OpenStruct.new(
        city: autocompleter.city,
        state:
          (
            if autocompleter.state
              StateMapper.to_name(autocompleter.state.to_sym)
            else
              nil
            end
          ),
        state_abbr: autocompleter.state,
        zipcode: zipcode
      )
    end
  end
end

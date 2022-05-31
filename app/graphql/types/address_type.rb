module Types
  class AddressType < BaseObject
    field :street_line_1,
          String,
          null: true,
          description: 'Street address, eg: 123 Main St.'
    field :street_line_2,
          String,
          null: true,
          description: 'Secondary address information, eg: Apt 2'
    field :city, String, null: true, description: 'US city name, eg: Chicago'
    field :state,
          String,
          null: true,
          description: 'US state abbreviation, eg: NY'
    field :postal_code,
          String,
          null: true,
          description: 'US zip code, eg: 90210'

    # Needed for AddressType usage in GooglePayTokenType
    field :country,
          String,
          null: true,
          description: 'Abbreviation of what country (typically US)'
    field :phone,
          String,
          null: true,
          description:
            'The phone number associated with this address (rarely used, e.g. google pay provisioning'
    field :name,
          String,
          null: true,
          description: 'The name of the person at this address'
  end
end

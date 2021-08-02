module Types
  module Input
    class AddressInputType < Types::BaseInputObject
      argument :street_line_1,
               String,
               required: true,
               description: 'Street address, eg: 123 Main St.'
      argument :street_line_2,
               String,
               required: false,
               description: 'Secondary address information, eg: Apt 2'
      argument :city,
               String,
               required: true,
               description: 'US city name, eg: Chicago'
      argument :state,
               String,
               required: true,
               description: 'US state abbreviation, eg: NY'
      argument :postal_code,
               String,
               required: true,
               description: 'US zip code, eg: 90210'
    end
  end
end

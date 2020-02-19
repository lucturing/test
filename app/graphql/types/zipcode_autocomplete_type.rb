module Types
  class ZipcodeAutocompleteType < BaseObject
    description 'Autocompletion a zipcode to city and state'

    field :city, String, null: true
    field :state, String, null: true
    field :state_abbr, String, null: true
    field :zipcode, String, null: true
  end
end

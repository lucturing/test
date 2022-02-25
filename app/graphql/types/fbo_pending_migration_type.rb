# DEPRECATED
module Types
  class FboPendingMigrationType < BaseObject
    description 'DEPRECATED: Data fields for the user migration to new account.'

    field :id, ID, null: true
    field :date_of_birth, String, null: true

    field :city, String, null: true
    field :state, String, null: true
    field :street_address_1, String, null: true
    field :street_address_2, String, null: true
    field :zipcode, String, null: true

    field :mailing_city, String, null: true
    field :mailing_state, String, null: true
    field :mailing_street_address_1, String, null: true
    field :mailing_street_address_2, String, null: true
    field :mailing_zipcode, String, null: true
  end
end

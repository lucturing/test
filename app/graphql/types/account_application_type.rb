module Types
  class AccountApplicationType < BaseObject
    description 'A application for a Zeta account'

    field :id, ID, null: true
    field :status, String, null: true

    field :submitted_city, String, null: true
    field :submitted_country, String, null: true
    field :submitted_date_of_birth, String, null: true
    field :submitted_email, String, null: true
    field :submitted_first_name, String, null: true
    field :submitted_individual_annual_income, String, null: true
    field :submitted_last_name, String, null: true
    field :submitted_occupation, String, null: true
    field :submitted_pay_frequency, String, null: true
    field :submitted_phone_number, String, null: true
    field :submitted_source_of_income, String, null: true
    field :submitted_state, String, null: true
    field :submitted_street_address_1, String, null: true
    field :submitted_street_address_2, String, null: true
    field :submitted_zipcode, String, null: true
  end
end

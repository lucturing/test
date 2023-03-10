module Types
  class ProfileType < BaseObject
    description "A user's profile"

    field :id, ID, null: true
    field :anniversary, String, null: true
    def anniversary
      @object.anniversary&.iso8601
    end

    field :city, String, null: true

    field :date_of_birth, GraphQL::Types::ISO8601Date, null: true

    field :avatar, Types::AssetType, null: true
    field :editable, Boolean, null: true, method: :editable?
    field :individual_annual_income, String, null: true
    field :legal_first_name, String, null: true
    field :occupation, String, null: true
    field :pay_frequency, String, null: true
    field :source_of_income, String, null: true
    field :state, String, null: true
    field :street_address_1, String, null: true
    field :street_address_2, String, null: true
    field :zipcode, String, null: true

    field :mailing_state, String, null: true
    field :mailing_street_address_1, String, null: true
    field :mailing_street_address_2, String, null: true
    field :mailing_zipcode, String, null: true
    field :mailing_city, String, null: true
    field :ssn_set, Boolean, null: true
    def ssn_set
      @object.ssn_last_4.present? && @object.ssn_token.present?
    end
    field :dec_2021_attestation_at, GraphQL::Types::ISO8601Date, null: true
    field :rdc_jan_2022_attestation_at, GraphQL::Types::ISO8601Date, null: true
    field :june_2022_attested_at, GraphQL::Types::ISO8601Date, null: true
  end
end

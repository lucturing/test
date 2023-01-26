module Types
  class AdminInfoChangeRequestType < BaseObject
    description 'A personal information change request for a given user'

    field :id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :completed_on, GraphQL::Types::ISO8601Date, null: true

    field :status, String, null: true
    field :user, Types::UserType, null: true
    field :approved_by, Types::AdminType, null: true
    field :assets, [Types::AssetType], null: true
    field :conversation, Types::ConversationType, null: true
    field :apply_to, [String], null: true

    field :street_address_1, String, null: true
    field :street_address_2, String, null: true
    field :city, String, null: true
    field :state, String, null: true
    field :zipcode, String, null: true

    field :mailing_street_address_1, String, null: true
    field :mailing_street_address_2, String, null: true
    field :mailing_city, String, null: true
    field :mailing_state, String, null: true
    field :mailing_zipcode, String, null: true
  end
end

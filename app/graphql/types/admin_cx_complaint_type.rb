module Types
  class AdminCxComplaintType < BaseObject
    description 'A cx complaint record'

    field :id, ID, null: true
    field :cx_lead, String, null: true
    field :date_of_complaint, GraphQL::Types::ISO8601Date, null: true
    field :description, String, null: true
    field :raised_to_compliance, Boolean, null: true
    field :requester, Types::AdminUserType, null: true
    field :resolution, String, null: true
    field :status, String, null: true
    field :tag, String, null: true
    field :sub_tag, String, null: true
    field :user_ids, [ID], null: true
    field :conversation_id, ID, null: true
    field :creator_id, ID, null: true
    field :creator_type, String, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :transactions, [Types::TransactionType], null: true, method: :trans
  end
end

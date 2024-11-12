module Types
  class PaycheckStreamType < BaseObject
    description 'Paycheck Streams detected against an account'

    field :id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :company_desc, String, null: true
    field :company_name, String, null: true
    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :first_occurrence_at, GraphQL::Types::ISO8601Date, null: true
    field :frequency, String, null: true
    field :last_occurrence_at, GraphQL::Types::ISO8601Date, null: true
    field :recipient_name, String, null: true, method: :name
    field :account_id, ID, null: true
    field :company_external_id, String, null: true
    field :owner_id, ID, null: true
    field :owner, Types::UserType, null: true,
                                   description: 'The owner associated with this stream (optional)'
    field :recurring_deposit_id, ID, null: true
    field :average_amount_in_cents, Integer, null: true
    field :latest_amount_in_cents, Integer, null: true
    field :next_occurrence_at, GraphQL::Types::ISO8601Date, null: true
  end
end

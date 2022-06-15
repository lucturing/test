module Types
  class LossRecordType < BaseObject
    description 'Losses of various types attributed to an account'

    field :account_id,
          ID,
          null: true,
          description: 'The ID of the account that incurred loss'
    field :category,
          Types::Enum::LossRecordCategoryType,
          null: true,
          description: 'Type of loss incurred'
    field :loss_in_cents,
          Integer,
          null: true,
          description: 'Amount incurred in this instance in cents'
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end

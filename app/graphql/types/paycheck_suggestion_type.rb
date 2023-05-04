module Types
  class PaycheckSuggestionType < BaseObject
    description 'Paycheck Suggestions based on collected metadata'

    field :id, ID, null: true
    field :average_amount_in_cents,
          Integer,
          null: true,
          description: 'Average amount in cents over all detected transactions'
    field :last_amount_in_cents,
          Integer,
          null: true,
          description: 'Last detected amount in cents'
    field :name, String, null: true, method: :merchant_name
    field :frequency, String, null: true
    field :last_date,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'Date of the most recent detected transaction'
    field :first_date,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'Date of the first detected transaction'
    field :next_predicted_date,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'Date of the next predicted paycheck'
  end
end

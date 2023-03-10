module Types
  class BillSuggestionType < BaseObject
    description 'Bill Suggestions based on collected metadata'

    field :id, ID, null: true
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The suggested amount'
    field :name, String, null: true
    field :last_date, GraphQL::Types::ISO8601Date, null: true
    field :frequency, String, null: true
    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :month_one, Integer, null: true
    field :month_two, Integer, null: true
    field :starts_on, GraphQL::Types::ISO8601Date, null: true
    field :category, String, null: true
    field :source, Types::Union::TransferrableSource, null: true
  end
end

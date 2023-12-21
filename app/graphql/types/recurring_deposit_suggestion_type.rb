module Types
  class RecurringDepositSuggestionType < BaseObject
    description 'Recurring deposit suggestions based on collected metadata'

    field :id, ID, null: true
    field :average_amount_in_cents,
          Integer,
          null: true,
          description: 'Average amount in cents over all detected transactions'
    field :category,
          String,
          null: true,
          description: 'Category of the latest detected transaction'
    def category
      cat = object.try(:category)
      cat.is_a?(Array) ? cat.first : cat
    end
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
          description: 'Date of the next predicted recurrence'
    field :date_editable, Boolean, null: true
    def date_editable
      case object
      when ::RecurringDeposits::Presenters::Suggestion
        object.date_editable
      else
        true
      end
    end
    field :source_type, String, null: true
    def source_type
      case object
      when ::RecurringDeposits::Presenters::Suggestion
        object.source_type
      else
        # TODO: Consider returning `Tran` and the ID of the latest transaction
        # if this is a RecurringItemStream. Could allow us to free ourselves
        object.class.name
      end
    end
    field :flow, String, null: true
    def flow
      object.try(:flow).presence || 'other_deposit'
    end
  end
end

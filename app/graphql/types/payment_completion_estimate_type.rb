module Types
  class PendingInvitationType < BaseObject
    class DateRangeType < BaseObject
      description 'A range of dates with a finite start & end'
      field :from,
            GraphQL::Types::ISO8601Date,
            null: false,
            description: 'The beginning of this date range'
      field :to,
            GraphQL::Types::ISO8601Date,
            null: false,
            description: 'The end of this date range'
    end

    field :estimated_arrival, DateRangeType, null: true
    field :errors, [Types::ErrorType], null: true
  end
end

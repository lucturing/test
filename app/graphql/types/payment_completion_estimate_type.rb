module Types
  class PaymentCompletionEstimateType < BaseObject
    description 'A range of estimated payment arrival dates'

    field :adjusted_send_on,
          GraphQL::Types::ISO8601Date,
          null: false,
          description:
            "The user's chosen sendOn date or the next closest valid banking date"
    field :from,
          GraphQL::Types::ISO8601Date,
          null: false,
          description: 'The beginning of this date range'
    field :to,
          GraphQL::Types::ISO8601Date,
          null: false,
          description: 'The end of this date range'
  end
end

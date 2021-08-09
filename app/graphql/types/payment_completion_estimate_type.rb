module Types
  class PaymentCompletionEstimateType < BaseObject
    description 'A range of estimated payment arrival dates'

    field :adjusted_send_on,
          GraphQL::Types::ISO8601Date,
          null: false,
          description:
            "The user's chosen sendOn date or the next closest valid banking date"
    field :start_date,
          GraphQL::Types::ISO8601Date,
          null: false,
          description: 'The beginning of this date range'
    field :end_date,
          GraphQL::Types::ISO8601Date,
          null: false,
          description: 'The end of this date range'
    field :payment_method, #todo: enum
          String,
          null: false,
          description: 'The payment method this estimate was generated for'
    field :service,
          Types::Enum::TransferServiceType,
          null: true,
          description:
            'Standard or same-day ACH service. Only applies to ACH transfers.'
    field :errors, [Types::ErrorType], null: true
  end
end

module Resolvers
  class PaymentCompletionEstimate < BaseResolver
    argument :payment_type,
             Types::Enum::PaymentType,
             description: 'The type of payment being sent',
             required: true

    argument :send_on,
             GraphQL::Types::ISO8601Date,
             description: 'Date the payment will be sent',
             required: true

    argument :ach_service,
             Types::Enum::TransferServiceType,
             description: 'Only required for ACH payments. Sameday/Standard',
             required: false

    argument :ach_type,
             Types::Enum::TransferServiceType,
             description: 'Only required for ACH payments. Sameday/Standard',
             required: false

    type Types::PendingInvitationType, null: true

    def resolve(payment_type:, send_on:, service: 'standard')
      {}
    end
  end
end

module Resolvers
  class PaymentCompletionEstimate < BaseResolver
    argument :payment_method,
             Types::Enum::PaymentType,
             description: 'The type of payment being sent',
             required: true

    argument :send_on,
             GraphQL::Types::ISO8601Date,
             description: 'Date the payment will be sent',
             required: true

    type Types::PaymentCompletionEstimateType, null: true

    def resolve(payment_method:, send_on:)
      Payments::CompletionEstimator.new(
        send_on: send_on,
        payment_method: payment_method
      ).to_hash
    end
  end
end

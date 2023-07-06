module Mutations
  class ProcessPaydayInstance < BaseMutation
    description 'Forces processing of a payday instance by a user'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the payday instance to process'
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'

    field :payday_instance, Types::PaydayInstanceType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, idempotency_key: nil)
      unless current_user
        return(
          OpenStruct.new(
            payday_instance: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      pi =
        PaydayInstance
          .includes(paycheck: :account)
          .find_by(id: id, paycheck: { account: current_user.accounts })

      unless pi
        return(
          OpenStruct.new(
            payday_instance: nil,
            errors: [
              error_response(
                'id',
                'This instance of your automation could not be found.'
              )
            ]
          )
        )
      end

      if pi.processed_at?
        return(
          OpenStruct.new(
            payday_instance: pi,
            errors: [
              error_response(
                'processed_at',
                'This instance of your automation has already been processed.'
              )
            ]
          )
        )
      end

      # Since we're forcing processing, we need to make sure the
      # instance is pending. If it's already processed, we can't
      # process it again without engineering intervention.
      pi.pending! unless pi.pending? || pi.sent?

      processor =
        PaydayInstances::Processor.new(
          payday_instance: pi.reload,
          skip_notifications: true,
          manual_processor: current_user,
          idempotency_key:
            idempotency_key ||
              "payday_reprocessing_#{pi.id}_#{Time.current.strftime('%Y%m%d%H')}"
        )
      processor.process

      OpenStruct.new(
        payday_instance: pi.reload,
        errors:
          processor.errors.map do |e|
            error_response(e.keys.first, e.values.first)
          end
      )
    end
  end
end

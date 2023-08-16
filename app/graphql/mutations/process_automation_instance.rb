module Mutations
  class ProcessAutomationInstance < BaseMutation
    description 'Forces processing of a automation instance by a user'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation instance to process'
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'

    field :payday_instance,
          Types::AutomationInstanceType,
          null: true,
          description: 'DEPRECATED'
    field :automation_instance, Types::AutomationInstanceType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, idempotency_key: nil)
      unless current_user
        return(
          OpenStruct.new(
            payday_instance: nil,
            automation_instance: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      pi =
        AutomationInstance
          .includes(automation: :account)
          .find_by(id: id, automation: { account: current_user.accounts })

      unless pi
        return(
          OpenStruct.new(
            payday_instance: nil,
            automation_instance: nil,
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
            automation_instance: pi,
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
        AutomationInstances::Processor.new(
          automation_instance: pi.reload,
          skip_notifications: true,
          manual_processor: current_user,
          idempotency_key:
            idempotency_key ||
              "automation_reprocessing_#{pi.id}_#{Time.current.strftime('%Y%m%d%H')}"
        )
      processor.process

      OpenStruct.new(
        payday_instance: pi.reload,
        automation_instance: pi.reload,
        errors:
          processor.errors.map do |e|
            error_response(e.keys.first, e.values.first)
          end
      )
    end
  end
end

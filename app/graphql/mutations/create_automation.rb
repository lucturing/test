module Mutations
  class CreateAutomation < BaseMutation
    description 'Creates an automation schema'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account'
    argument :active,
             Boolean,
             required: false,
             description: 'If this automation should be active'
    argument :amount_in_cents,
             Int,
             required: true,
             description: 'The amount paid on each instance of a automation'
    argument :name,
             String,
             required: true,
             description: 'The name of your automation'
    argument :starts_on,
             GraphQL::Types::ISO8601Date,
             required: true,
             description: 'The date your automation starts'
    argument :frequency,
             Types::Enum::PaycheckFrequencyType,
             required: true,
             description: 'How often you get paid'
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this automation'
    argument :day_one,
             Integer,
             required: true,
             description:
               'The first day number relative to the frequency. Weekly should be between 1 and 7, every_other_week, semi_monthly and monthly between 1 and 31 (depending on day count)'
    argument :day_two,
             Integer,
             required: false,
             description:
               'The second day number relative to the frequency. semi_monthly only. Should between 1 and 31 (depending on day count)'
    argument :recurring_stream_id,
             ID,
             required: false,
             description:
               '[DEPRECATED] Use source_type & source_id. The ID of the recurring item stream that spawned this automation'
    argument :automation_type,
             Types::Enum::AutomationTypeType,
             required: false,
             description: 'The type of automation'
    argument :source_type,
             Types::Enum::AutomationSourceType,
             required: false,
             description: 'The type of source for this automation'
    argument :source_id,
             ID,
             required: false,
             description: 'The ID of the source for this automation'
    argument :disbursement_strategy,
             Types::Enum::AutomationDisbursementStrategyType,
             required: false,
             description: 'The strategy for disbursements'
    argument :fallback_to_ats,
             Boolean,
             required: false,
             description: 'If this automation should fallback to ATS for funding deficits'
    argument :idempotency_key,
             String,
             required: false,
             description: 'Idempotency key'

    field :automation, Types::AutomationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(idempotency_key: nil, **args)
      unless current_user
        return(
          OpenStruct.new(
            paycheck: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if idempotency_key.present?
        begin
          IdempotencyKey.create(
            key: idempotency_key,
            location: self.class.name,
            user_id: current_user.id
          )
        rescue ActiveRecord::RecordNotUnique
          return(
            OpenStruct.new(
              paycheck: nil,
              errors: [error_response('idempotency_key',
                                      'has already been used.')]
            )
          )
        end
      end

      creator = Automations::Creator.new(data: args, creator: current_user)

      creator.process

      if creator.errors.empty? && creator.automation.persisted?
        # log if paycheck and automation are not the same schedule
        if creator.automation.reload.source.is_a?(PaycheckStream) &&
           (
             creator.automation.frequency != creator.automation.source.frequency ||
             creator.automation.day_one != creator.automation.source.day_one ||
             creator.automation.day_two != creator.automation.source.day_two
           )
          changed_field = if creator.automation.frequency != creator.automation.source.frequency
                            'frequency'
                          elsif creator.automation.day_one != creator.automation.source.day_one
                            'day_one'
                          elsif creator.automation.day_two != creator.automation.source.day_two
                            'day_two'
                          end
          AnalyticsEvent.create(
            name: 'paycheck-stream-updated',
            user: current_user,
            data: {
              field: changed_field,
              automation_frequency: creator.automation.frequency,
              automation_day_one: creator.automation.day_one,
              automation_day_two: creator.automation.day_two,
              paycheck_frequency: creator.automation.source.frequency,
              paycheck_day_one: creator.automation.source.day_one,
              paycheck_day_two: creator.automation.source.day_two
            }
          )
        end
        return(
          OpenStruct.new(
            paycheck: creator.automation,
            automation: creator.automation,
            errors: []
          )
        )
      end

      OpenStruct.new(
        paycheck: creator.automation.persisted? ? creator.automation : nil,
        automation: creator.automation.persisted? ? creator.automation : nil,
        errors: creator.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end

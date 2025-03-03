module Mutations
  class CreateAutomationWithRule < BaseMutation
    description 'Creates an automation and rule automation'

    argument :account_id,
             ID,
             required: true,
             description: 'The ID of the account'
    argument :active,
             Boolean,
             required: false,
             description: 'If this automation should be active'
    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount of the automation in cents'
    argument :automation_id_to_replace,
             ID,
             required: false,
             description:
               'The ID of an existing automation that this one will replace'
    argument :automation_type,
             Types::Enum::AutomationTypeType,
             required: false,
             description: 'The type of automation'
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
    argument :disbursement_strategy,
             Types::Enum::AutomationDisbursementStrategyType,
             required: false,
             description: 'The disbursement strategy for this automation'
    argument :disbursements,
             [Types::Input::DisbursementInputType],
             required: false,
             description: 'A collection of any disbursements for the rule'
    argument :fallback_to_ats,
             Boolean,
             required: false,
             description: 'If this automation should fallback to ATS for funding deficits'
    argument :frequency,
             Types::Enum::PaycheckFrequencyType,
             required: true,
             description: 'How often you get paid'
    argument :name,
             String,
             required: true,
             description: 'The name of your automation'
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this automation'
    argument :paycheck_id_to_replace,
             ID,
             required: false,
             description:
               'DEPRECATED - The ID of an existing automation that this one will replace'
    argument :recurring_stream_id,
             ID,
             required: false,
             description:
               'The ID recurring item stream that spawned this automation'
    argument :source_id,
             ID,
             required: false,
             description: 'The ID of the source for this automation'
    argument :source_type,
             Types::Enum::AutomationSourceType,
             required: false,
             description: 'The type of source for this automation'
    argument :starts_on,
             GraphQL::Types::ISO8601Date,
             required: true,
             description: 'The date your automation starts'
    argument :idempotency_key,
             String,
             required: false,
             description: 'Idempotency key'

    field :paycheck,
          Types::AutomationType,
          null: true,
          description: 'DEPRECATED'
    field :automation, Types::AutomationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(idempotency_key: nil, **args)
      unless current_user
        return(
          OpenStruct.new(
            paycheck: nil,
            automation: nil,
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

      # only use automation_id_to_replace now.
      creator_args = args.dup
      if creator_args[:paycheck_id_to_replace].present? &&
         !creator_args[:automation_id_to_replace].present?
        creator_args[:automation_id_to_replace] =
          creator_args[:paycheck_id_to_replace]
      end

      creator =
        Automations::Creator.new(data: creator_args, creator: current_user)

      creator.process

      unless creator.errors.empty? && creator.automation.persisted?
        return(
          OpenStruct.new(
            paycheck: nil,
            automation: nil,
            errors:
              creator.errors.map { |e| error_response(e[:field], e[:error]) }
          )
        )
      end

      rule_creator =
        AutomationRules::Creator.new(
          automation: creator.automation,
          disbursements: args[:disbursements],
          creator: current_user,
          automation_id_to_replace: creator_args[:automation_id_to_replace]
        )
      rule_creator.process

      unless rule_creator.errors.empty? &&
             rule_creator.automation_rule.persisted?
        creator.automation.destroy

        return(
          OpenStruct.new(
            paycheck: nil,
            automation: nil,
            errors:
              rule_creator.errors.map do |e|
                error_response(e[:field], e[:error])
              end
          )
        )
      end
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

      OpenStruct.new(
        paycheck: creator.automation,
        automation: creator.automation,
        errors: []
      )
    end
  end
end

module Mutations
  class EditAutomation < BaseMutation
    description 'Edits an automation schema'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation youre editing'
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
    argument :active,
             Boolean,
             required: false,
             description: 'If this automation should be active'
    argument :owner_id,
             ID,
             required: false,
             description: 'The ID of the user that owns this automation'
    argument :disbursement_strategy,
             Types::Enum::AutomationDisbursementStrategyType,
             required: false,
             description: 'The strategy for disbursements'
    argument :fallback_to_ats,
             Boolean,
             required: false,
             description: 'If this automation should fallback to ATS for funding deficits'
    field :paycheck,
          Types::AutomationType,
          null: true,
          description: 'DEPRECATED'
    field :automation, Types::AutomationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            paycheck: nil,
            automation: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      log_event(name: 'edit_automation', data: args)

      automation = current_user.automations.find_by(id:)

      unless automation
        return(
          OpenStruct.new(
            paycheck: nil,
            automation: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      editor = Automations::Editor.new(automation:, data: args)
      editor.process

      if editor.errors.empty? && editor.automation.persisted?
        return(
          OpenStruct.new(
            paycheck: editor.automation,
            automation: editor.automation,
            errors: []
          )
        )
      end

      OpenStruct.new(
        paycheck: nil,
        automation: nil,
        errors: editor.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end

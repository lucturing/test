module Types
  class AutomationAutoSuggestionType < BaseObject
    description 'Suggested sources and disbursements for new/updated automation'

    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :account_id,
          ID,
          null: true,
          description: 'The ID of the account this automation will be associated with'
    field :active,
          Boolean,
          null: true,
          description: 'Whether the automation should be created as active'
    field :amount_in_cents,
          Integer,
          null: true,
          description: 'Predicted incoming amount in cents'
    field :automation_id_to_replace,
          ID,
          null: true,
          description: 'Null unless this is a replacement suggestion'
    field :automation_type,
          String,
          null: true,
          description: 'The type of automation (Paycheck, RecurringDeposit)'
    field :day_one,
          Integer,
          null: true,
          description: 'Day of week or month the automation is scheduled to run on'
    field :day_two,
          Integer,
          null: true,
          description: 'Day of month the automation is scheduled to run on if applicable'
    field :disbursement_strategy,
          String,
          null: true,
          description: 'The strategy for disbursing funds (user-defined, lunchlady)'
    field :disbursement_suggestions,
          [Types::AutomationDisbursementSuggestionType],
          null: true,
          description: 'Predicted disbursements'
    field :fallback_to_ats,
          Boolean,
          null: true,
          description: 'Whether to fallback to ATS while disbursing'
    field :frequency, String, null: true, description: 'Schedule frequency'
    field :name, String, null: true, description: 'The name of the automation'
    field :next_predicted_date,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'The next expected date the source will recur'
    field :owner_name,
          String,
          null: true,
          description: 'The name of the user associated with the source'
    field :owner_id,
          ID,
          null: true,
          description: 'The ID of the user associated with the source'
    field :source_id,
          ID,
          null: true,
          description: 'The ID of the source of this automation'
    field :source_type,
          String,
          null: true,
          description: 'The class type of the source of this automation'
    field :starts_on,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'The date the automation will start (default today)'
  end
end

module Types
  class AutomationType < BaseObject
    description 'Automations with rules and schema'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :activated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :active, Boolean, null: true, method: :active?
    field :amount_in_cents, Integer, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :creator_id, ID, null: true
    field :creator_name, String, null: true
    def creator_name
      object.creator&.name
    end
    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :deleter_id, ID, null: true
    field :deleter_type, String, null: true
    field :derived_schedule_dates, [GraphQL::Types::ISO8601Date], null: true
    field :disbursement_strategy,
          Types::Enum::AutomationDisbursementStrategyType,
          null: true
    field :frequency, String, null: true
    field :name, String, null: true
    field :next_predicted_date, GraphQL::Types::ISO8601Date, null: true
    field :starts_on, GraphQL::Types::ISO8601Date, null: true
    def starts_on
      # Starts on is used by the front-end to calculate when changes going forward should be made from
      object.next_predicted_date || object.starts_on
    end
    field :automation_type, String, null: true, method: :type
    field :owner_id, ID, null: true
    field :owner_name, String, null: true
    def owner_name
      object.owner&.name
    end

    field :automation_rules, [Types::AutomationRuleType], null: true
    field :paycheck_rules,
          [Types::AutomationRuleType],
          null: true,
          method: :automation_rules,
          description: 'DEPRECATED'

    field :automation_instances, [Types::AutomationInstanceType], null: true
    field :payday_instances,
          [Types::AutomationInstanceType],
          null: true,
          method: :automation_instances,
          description: 'DEPRECATED'

    field :recurring_item_stream_id, ID, null: true
    field :schedule_editable, Boolean, null: true, method: :schedule_editable?
    field :source_id, ID, null: true
    field :source_type, String, null: true
    field :source, Types::Union::AutomationSourceType, null: true

    field :subaccount_disbursement_amount_in_cents,
          Integer,
          null: true,
          description: 'The amount that is expected to disburse to a given subaccount.' do
      argument :subaccount_id, ID, required: false
    end
    def subaccount_disbursement_amount_in_cents(subaccount_id: nil)
      return 0 unless subaccount_id

      object
        .automation_rule_disbursements
        .find_by(target_id: subaccount_id,
                 target_type: [Goal.name,
                               BillReserve.name])
        &.expected_or_processed_amount_in_cents || 0
    end
    field :fallback_to_ats, Boolean, null: true
    field :overallocated,
          Boolean,
          null: true,
          method: :overallocated?,
          description: 'Whether the automation is overallocated based on next unprocessed instance.'
  end
end

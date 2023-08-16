module Types
  class AutomationRuleType < BaseObject
    description 'Automation rule, including disbursement details'

    field :id, ID, null: true

    field :automation_id, ID, null: true
    field :paycheck_id,
          ID,
          null: true,
          description: 'DEPRECATED',
          method: :automation_id

    field :automation_cycle, String, null: true
    field :paycheck_cycle,
          String,
          null: true,
          description: 'DEPRECATED',
          method: :automation_cycle

    field :disbursements, [Types::DisbursementEffectType], null: true
  end
end

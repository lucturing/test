module Types
  class PaycheckRuleType < BaseObject
    description 'Paycheck automation rule, including disbursement details'

    field :id, ID, null: true
    field :paycheck_id, ID, null: true
    field :paycheck_cycle, String, null: true
    field :disbursements, [Types::DisbursementEffectType], null: true
  end
end

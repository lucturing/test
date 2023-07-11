module Types
  class PaydayInstanceType < BaseObject
    description 'Instance of a payday automation rule, including disbursement details'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :disbursements, [Types::DisbursementEffectType], null: true
    def disbursements
      object.disbursements.presence || object.paycheck_rule.disbursements
    end
    field :frequency, String, null: true
    field :manually_processed, Boolean, null: true, method: :manually_processed?
    field :paycheck, Types::PaycheckType, null: true
    field :paycheck_id, ID, null: true
    field :paycheck_rule, Types::PaycheckRuleType, null: true
    field :paycheck_rule_id, ID, null: true
    field :paycheck_name, String, null: true
    def paycheck_name
      object.paycheck.name
    end
    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :process_on, GraphQL::Types::ISO8601Date, null: true
    field :results, [Types::DisbursementEffectType], null: true
    field :status, String, null: true
    field :tran,
          Types::TransactionType,
          null: true,
          description: 'The transaction that triggered processing'
    field :trans,
          [Types::TransactionType],
          null: true,
          description:
            'Transactions that were created by processing this instance.',
          method: :display_trans
  end
end

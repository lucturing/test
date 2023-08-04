module Types
  class PaydayInstanceType < BaseObject
    description 'Instance of a payday automation rule, including disbursement details'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :disbursements, [Types::DisbursementEffectType], null: true
    def disbursements
      if current_admin.present? ||
           object.paycheck.account_id.in?(current_user.accounts.map(&:id))
        object.disbursements.presence || object.paycheck_rule.disbursements
      else
        []
      end
    end
    field :frequency, String, null: true
    field :manually_processed, Boolean, null: true, method: :manually_processed?
    field :paycheck, Types::PaycheckType, null: true
    def paycheck
      return object.paycheck if current_admin
      if object.paycheck.account_id.in?(current_user.accounts.map(&:id))
        object.paycheck
      else
        nil
      end
    end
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
    def tran
      return object.tran if current_admin

      if object.tran && current_user
        if object.tran.account_id.in?(current_user.accounts.map(&:id))
          object.tran
        else
          nil
        end
      end
    end
    field :trans,
          [Types::TransactionType],
          null: true,
          description:
            'Transactions that were created by processing this instance.'
    def trans
      return object.display_trans if current_admin
      if object.paycheck.account_id.in?(current_user.accounts.map(&:id))
        object.display_trans
      else
        object.display_trans(for_accounts: current_user.accounts)
      end
    end
  end
end

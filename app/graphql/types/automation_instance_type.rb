module Types
  class AutomationInstanceType < BaseObject
    description 'Instance of a automation rule, including disbursement details'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :disbursements, [Types::DisbursementEffectType], null: true
    def disbursements
      if current_admin.present?
        object.existing_or_expected_disbursements
      elsif object.automation.account_id.in?(current_user.accounts.map(&:id))
        object.existing_or_expected_disbursements
      else
        []
      end
    end

    field :frequency, String, null: true
    field :manually_processed, Boolean, null: true, method: :manually_processed?

    field :automation, Types::AutomationType, null: true
    def automation
      return object.automation if current_admin

      if object.automation.account_id.in?(current_user.accounts.map(&:id))
        object.automation
      end
    end

    field :paycheck,
          Types::AutomationType,
          null: true,
          description: 'DEPRECATED'
    def paycheck
      return object.automation if current_admin

      if object.automation.account_id.in?(current_user.accounts.map(&:id))
        object.automation
      end
    end

    field :automation_id, ID, null: true
    field :paycheck_id,
          ID,
          null: true,
          method: :automation_id,
          description: 'DEPRECATED'

    field :automation_rule, Types::AutomationRuleType, null: true
    field :paycheck_rule,
          Types::AutomationRuleType,
          null: true,
          description: 'DEPRECATED',
          method: :automation_rule

    field :automation_rule_id, ID, null: true
    field :paycheck_rule_id,
          ID,
          null: true,
          method: :automation_rule_id,
          description: 'DEPRECATED'

    field :automation_name, String, null: true
    def automation_name
      object.automation.name
    end

    field :paycheck_name, String, null: true, description: 'DEPRECATED'
    def paycheck_name
      object.automation.name
    end

    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :process_on, GraphQL::Types::ISO8601Date, null: true
    field :results,
          [Types::DisbursementEffectType],
          null: true,
          method: :automation_disbursements
    field :status, String, null: true
    field :error_message, String, null: true
    field :tran,
          Types::TransactionType,
          null: true,
          description: 'The transaction that triggered processing'
    def tran
      return object.tran if current_admin

      return unless object.tran && current_user

      return unless object.tran.account_id.in?(current_user.accounts.map(&:id))

      object.tran
    end
    field :trans,
          [Types::TransactionType],
          null: true,
          description:
            'Transactions that were created by processing this instance.'
    def trans
      return object.display_trans if current_admin

      if object.automation.account_id.in?(current_user.accounts.map(&:id))
        object.display_trans
      else
        object.display_trans(for_accounts: current_user.accounts)
      end
    end

    field :fallback_used, Boolean, null: true
    field :fallback_amount_in_cents, Integer, null: true
  end
end

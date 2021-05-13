module Mutations
  class EditRuleFromTransaction < BaseMutation
    description 'Edit a transaction rule (which replaces the rule)'

    argument :transaction_id,
             ID,
             required: true,
             description:
               'The ID of the transaction to update from transaction data'
    argument :current_rule_type,
             Types::Enum::RuleType,
             required: true,
             description:
               'The rule type to use for looking up the rule from the provided transaction'
    argument :new_rule_type,
             Types::Enum::RuleType,
             required: true, description: 'The rule type to update the rule to'

    field :archived_rule, Types::RuleType, null: true
    field :rule, Types::RuleType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(transaction_id:, current_rule_type:, new_rule_type:)
      unless current_user
        return(
          OpenStruct.new(
            archived_rule: nil,
            rule: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      tx =
        Tran.find_by(
          account_id: current_user.accounts.map(&:id), id: transaction_id
        )
      unless tx
        return(
          OpenStruct.new(
            archived_rule: nil,
            rule: nil,
            errors: [error_response('transaction_id', 'could not be found')]
          )
        )
      end

      rule =
        tx.applied_rules.find_by(
          rule_type: current_rule_type,
          creator: [current_user.id, current_user.partner&.id].compact
        )

      unless rule
        return(
          OpenStruct.new(
            archived_rule: nil,
            rule: nil,
            errors: [
              error_response(
                'rule_type',
                'could not be found for the transaction'
              )
            ]
          )
        )
      end

      creator =
        Rules::Creator.new(tx: tx, user: current_user, rule_type: new_rule_type)
      new_rule = creator.create

      if new_rule && new_rule.persisted?
        rule.update(deactivated_at: Time.current)
        log_event(
          name: 'rule-edited',
          source: 'Mutations::EditRuleFromTransaction',
          data: { new_id: new_rule.id, old_id: rule.id }
        )
        OpenStruct.new(archived_rule: rule, rule: new_rule, errors: [])
      else
        log_event(
          name: 'rule-edit-failed',
          source: 'Mutations::EditRuleFromTransaction',
          data: { id: rule.id, errors: creator.errors }
        )
        OpenStruct.new(
          archived_rule: nil, rule: nil, errors: model_errors(new_rule)
        )
      end
    end
  end
end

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
             required: true,
             description: 'The rule type to update the rule to'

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
          account_id: current_user.accounts.map(&:id),
          id: transaction_id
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

      if new_rule_type != current_rule_type
        if new_rule_type == 'category'
          query =
            Rule
              .for_account(tx.account)
              .where(name_criteria: tx.name.downcase, rule_type: new_rule_type)
          query = query.where.not(id: rule.id) if rule
          conflicting_rule = query.exists?
          if conflicting_rule
            return(
              OpenStruct.new(
                archived_rule: nil,
                rule: nil,
                errors: [
                  error_response(
                    'new_rule_type',
                    "A category rule already exists for the name #{
                      tx.name
                    } for this account."
                  )
                ]
              )
            )
          end
        elsif new_rule_type.in?(%w[spend_from_bill spend_from_goal])
          query =
            Rule
              .for_account(tx.account)
              .where(
                name_criteria: tx.name.downcase,
                rule_type: %w[spend_from_bill spend_from_goal]
              )
          query = query.where.not(id: rule.id) if rule
          conflicting_rule = query.exists?
          if conflicting_rule
            return(
              OpenStruct.new(
                archived_rule: nil,
                rule: nil,
                errors: [
                  error_response(
                    'new_rule_type',
                    "A 'spend from' rule already exists for the name #{
                      tx.name
                    } for this account."
                  )
                ]
              )
            )
          end
        end
      end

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

      rule.update(deleted_at: Time.current)
      creator =
        Rules::Creator.new(tx: tx, user: current_user, rule_type: new_rule_type)
      new_rule = creator.create

      if new_rule && new_rule.persisted?
        log_event(
          name: 'rule-edited',
          source: 'Mutations::EditRuleFromTransaction',
          data: {
            new_id: new_rule.id,
            old_id: rule.id
          }
        )
        OpenStruct.new(archived_rule: rule, rule: new_rule, errors: [])
      else
        rule.update(deleted_at: nil)
        log_event(
          name: 'rule-edit-failed',
          source: 'Mutations::EditRuleFromTransaction',
          data: {
            id: rule.id,
            errors: creator.errors
          }
        )
        OpenStruct.new(
          archived_rule: nil,
          rule: nil,
          errors:
            creator.errors.map do |err|
              error_response(err.keys[0].to_s, err.values[0])
            end
        )
      end
    end
  end
end

module Mutations
  class CreateRule < BaseMutation
    description 'Creates a transaction rule for an account'

    argument :transaction_id, ID, required: true
    argument :rule_type, Types::Enum::RuleType, required: true

    field :rule, Types::RuleType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(transaction_id:, rule_type:)
      unless current_user
        return(
          OpenStruct.new(
            rule: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      tx = Tran.find_by(account: current_user.accounts, id: transaction_id)

      unless tx
        return(
          OpenStruct.new(
            rule: nil,
            errors: [
              error_response(
                'transaction_id',
                'must be a valid transaction for rules'
              )
            ]
          )
        )
      end

      creator =
        Rules::Creator.new(tx: tx, user: current_user, rule_type: rule_type)
      rule = creator.create
      if rule&.persisted?
        tx.update(
          applied_rule_ids: (tx.applied_rule_ids + [rule.id]).uniq.compact
        )
        log_event(
          name: 'rule-created',
          source: 'Mutations::CreateRule',
          data: {
            id: rule.id
          }
        )
        OpenStruct.new(rule: rule, errors: [])
      else
        log_event(
          name: 'rule-creation-failed',
          source: 'Mutations::CreateRule',
          data: {
            errors: creator.errors
          }
        )
        OpenStruct.new(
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

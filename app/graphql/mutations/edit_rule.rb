module Mutations
  class EditRule < BaseMutation
    description 'Edit a rule (which replaces the rule)'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the rule being edited'

    argument :new_result,
             ID,
             required: true,
             description: 'The new result of the effect for the rule'

    field :rule,
          Types::RuleType,
          null: true,
          description: 'The new rule that was generated'
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, new_result:)
      unless current_user
        return(
          OpenStruct.new(
            rule: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      rule =
        Rule
          .where(
            creator_id: [current_user.id, current_user.partner&.id].compact
          )
          .find_by(id: id)

      unless rule
        return(
          OpenStruct.new(
            rule: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      new_rule = rule.dup
      new_rule.creator = current_user
      effect_key = new_rule.effect.keys[0]
      new_rule.effect = { effect_key => new_result.to_i }

      if new_rule.save
        rule.update(deleted_at: Time.current)
        OpenStruct.new(rule: new_rule, errors: [])
      else
        OpenStruct.new(rule: nil, errors: model_errors(new_rule))
      end
    end
  end
end

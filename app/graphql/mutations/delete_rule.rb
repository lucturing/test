module Mutations
  class DeleteRule < BaseMutation
    description 'Archives a transaction rule'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the rule being archived'

    field :ok, Boolean, null: true
    field :rule, Types::RuleType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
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
            ok: false,
            rule: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if rule.update(deleted_at: Time.current)
        OpenStruct.new(ok: true, rule: rule, errors: [])
      else
        OpenStruct.new(
          ok: false,
          rule: nil,
          errors: [error_response('id', 'could not be archived')]
        )
      end
    end
  end
end

module Mutations
  module Admin
    class ArchiveRule < BaseMutation
      description 'Archives a transaction rule'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the rule being archived'

      field :ok, Boolean, null: true
      field :rule, Types::RuleType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              rule: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        rule = Rule.find_by(id: id)

        unless rule
          return(
            OpenStruct.new(
              ok: false,
              rule: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        rule.update(deleted_at: Time.current)
        OpenStruct.new(ok: true, rule: rule, errors: [])
      end
    end
  end
end

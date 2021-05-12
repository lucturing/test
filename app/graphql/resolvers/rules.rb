module Resolvers
  class Rules < BaseResolver
    type [Types::RuleType], null: true

    def resolve
      return Rule.none unless current_user

      Rule.active.where(
        creator_id: [current_user.id, current_user.partner&.id].compact
      )
    end
  end
end

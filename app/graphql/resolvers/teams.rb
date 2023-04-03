module Resolvers
  class Teams < BaseResolver
    argument :scope, String, required: false

    type [Types::TeamType], null: true

    def resolve(scope: 'active')
      return Team.none unless current_user

      if scope == 'active'
        current_user.teams.active.order(:id)
      elsif scope == 'closed'
        current_user.teams.inactive.order(:id)
      end
    end
  end
end

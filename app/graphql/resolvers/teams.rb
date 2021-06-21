module Resolvers
  class Teams < BaseResolver
    type [Types::TeamType], null: true

    def resolve
      return Team.none unless current_user

      current_user.teams.order(:id)
    end
  end
end

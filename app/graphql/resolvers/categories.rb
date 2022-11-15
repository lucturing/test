module Resolvers
  class Categories < BaseResolver
    argument :team_id,
             ID,
             required: false,
             description: 'The team to restrict categories to'

    type [Types::CategoryType], null: true

    def resolve(team_id: nil)
      return Category.none unless current_user

      if team_id.present?
        current_user.active_teams.find_by(id: team_id).categories ||
          Category.none
      else
        current_user.earliest_active_team&.categories || Category.none
      end
    end
  end
end

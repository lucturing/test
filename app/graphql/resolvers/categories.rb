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
        current_user
          .teams
          .active
          .with_open_accounts
          .find_by(id: team_id)
          .categories || Category.none
      else
        # TODO: revert to commented-out code once final migrations have been run
        current_user.relationships.active.first&.categories || Category.none
        # current_user.teams.active.with_open_accounts.first&.categories ||
        #   Category.none
      end
    end
  end
end

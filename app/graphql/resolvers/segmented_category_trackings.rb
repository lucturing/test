module Resolvers
  class SegmentedCategoryTrackings < BaseResolver
    argument :team_id,
             ID,
             required: false,
             description: 'The team obtain trackers for'

    type Types::CategoryTrackingsFilteredView, null: true

    def resolve(team_id: nil)
      return OpenStruct.new(id: nil, month: [], week: []) unless current_user
      ids =
        if team_id.present?
          current_user
            .teams
            .active
            .with_open_accounts
            .find_by(id: team_id)
            &.categories
            &.pluck(:id) || []
        else
          # TODO: revert to commented-out code once final migrations have been run
          current_user.relationships.active.first&.categories&.pluck(:id) || []
          # current_user.teams.active.with_open_accounts.first&.categories&.pluck(:id) || []
        end

      OpenStruct.new(
        id: SecureRandom.hex,
        month: CategoryTracking.where(scope: 'month', category_id: ids),
        week: CategoryTracking.where(scope: 'week', category_id: ids)
      )
    end
  end
end

module Resolvers
  class SegmentedCategoryTrackings < BaseResolver
    argument :team_id,
             ID,
             required: false,
             description: 'The team obtain trackers for'

    type Types::CategoryTrackingsFilteredView, null: true

    def resolve(team_id: nil)
      return OpenStruct.new(id: nil, month: [], week: []) unless current_user
      categories =
        if team_id.present?
          current_user
            .teams
            .active
            .with_open_accounts
            .find_by(id: team_id)
            &.categories || Category.none
        else
          current_user.teams.active.with_open_accounts.first&.categories
        end

      OpenStruct.new(
        id: SecureRandom.hex,
        month:
          CategoryTracking.where(
            scope: 'month',
            category_id: categories&.pluck(:id)
          ),
        week:
          CategoryTracking.where(
            scope: 'week',
            category_id: categories&.pluck(:id)
          )
      )
    end
  end
end

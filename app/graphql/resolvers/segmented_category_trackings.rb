module Resolvers
  class SegmentedCategoryTrackings < BaseResolver
    argument :team_id,
             ID,
             required: false,
             description: 'The team obtain trackers for'

    type Types::CategoryTrackingsFilteredView, null: true

    # Category trackings also need to take a team ID
    # Need to update trackings to exist for only one team/both teams?
    # Check to make sure trackings one one team exist for both
    def resolve(team_id: nil)
      return OpenStruct.new(id: nil, month: [], week: []) unless current_user

      ids = Category.for_user(current_user).pluck(:id)
      OpenStruct.new(
        id: SecureRandom.hex,
        month: CategoryTracking.where(scope: 'month', category_id: ids),
        week: CategoryTracking.where(scope: 'week', category_id: ids)
      )
    end
  end
end

module Resolvers
  class SegmentedCategoryTrackings < BaseResolver
    type Types::CategoryTrackingsFilteredView, null: true

    def resolve
      return OpenStruct.new(id: nil, month: [], week: []) unless current_user

      ids = current_user.categories.pluck(:id)
      OpenStruct.new(
        id: SecureRandom.hex,
        month: CategoryTracking.where(scope: 'month', category_id: ids),
        week: CategoryTracking.where(scope: 'week', category_id: ids)
      )
    end
  end
end

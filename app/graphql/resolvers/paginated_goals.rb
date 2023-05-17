module Resolvers
  class PaginatedGoals < BaseResolver
    argument :account_ids, [ID], required: false
    argument :filter, Types::Enum::GoalFilterType, required: false
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false
    argument :sort_order, [ID], required: false

    type [Types::GoalType], null: true
    def resolve(
      filter: 'active',
      account_ids: nil,
      page: 1,
      per_page: 10,
      sort_order: []
    )
      return ::Goal.none unless current_user

      goals =
        current_user
          .goals
          .where(account_id: account_ids.presence || current_user.account_ids)
          .left_joins(:subaccount_user_preferences)
          .where(
            subaccount_user_preferences: {
              user_id: [current_user.id, nil]
            }
          )
          .order('subaccount_user_preferences.position asc NULLS LAST')

      if filter == 'active'
        goals.active
      elsif filter == 'hard'
        goals.archived
      elsif filter == 'soft'
        goals.soft_archived
      else
        goals
      end.paginate(page: page, per_page: per_page)
    end
  end
end

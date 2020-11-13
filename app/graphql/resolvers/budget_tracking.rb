module Resolvers
  class BudgetTracking < BaseResolver
    type Types::BudgetTrackingType, null: true

    argument :range_start,
             String,
             required: true,
             description:
               'The ISO8601 date/time with TZ for the start of the query range'
    argument :range_end,
             String,
             required: true,
             description:
               'The ISO8601 date/time with TZ for the end of the query range'
    argument :grouping,
             String,
             required: true,
             description:
               'The grouping of categories the segment is for. One of all, spend, deposit, transfer.'

    def resolve(range_start:, range_end:, grouping:)
      return [] unless current_user

      Budgets::Tracking.new(
        user: current_user,
        range_start: range_start,
        range_end: range_end,
        grouping: grouping
      ).data
    end
  end
end

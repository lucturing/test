module Resolvers
  class BudgetTracking < BaseResolver
    type Types::BudgetTrackingType, null: true

    argument :day,
             Integer,
             required: false,
             description: 'The day number being queried (necessary for weekly)'
    argument :month,
             String,
             required: true, description: 'The month number being queried'
    argument :year,
             String,
             required: true, description: 'The year number being queried'
    argument :frequency, String, required: true, description: 'week or month'
    argument :grouping,
             String,
             required: true,
             description:
               'The grouping of categories the segment is for. One of all, spend, deposit, transfer.'

    def resolve(day: 1, month:, year:, grouping:, frequency:)
      return [] unless current_user
      origin = Date.parse("#{year}-#{month}-#{day}").beginning_of_day
      range_start = nil
      range_end = nil
      if frequency == 'week'
        range_start = origin.beginning_of_week
        range_end = origin.end_of_week
      elsif frequency == 'month'
        range_start = origin.beginning_of_month
        range_end = origin.end_of_month
      end

      return [] unless range_start && range_end

      Budgets::Tracking.new(
        user: current_user,
        range_start: range_start,
        range_end: range_end,
        grouping: grouping
      ).data
    end
  end
end

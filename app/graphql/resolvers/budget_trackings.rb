module Resolvers
  class BudgetTrackings < BaseResolver
    type Types::BudgetTrackingType, null: true

    argument :day,
             Integer,
             required: false, description: 'The day of the month being queried'

    argument :month,
             Integer,
             required: true, description: 'The month number being queried'
    argument :year,
             Integer,
             required: true, description: 'The year number being queried'
    argument :frequency, String, required: true, description: 'week or month'
    argument :grouping,
             String,
             required: false,
             description:
               'The grouping of categories the segment is for. One of all, spend, deposit, transfer.'

    def resolve(day: 1, month:, year:, grouping: 'spend', frequency:)
      return [] unless current_user

      origin =
        begin
          Date.parse("#{year}-#{month}-#{day}").beginning_of_day
        rescue ArgumentError
          return nil
        end

      week_days =
        if month == 2
          [[1, 7], [8, 14], [15, 21], [22, origin.end_of_month.day]]
        else
          [[1, 7], [8, 14], [15, 21], [22, 28], [29, origin.end_of_month.day]]
        end

      groups =
        if frequency == 'week'
          week_days.map do |r|
            [
              Date.parse("#{year}-#{month}-#{r[0]}").beginning_of_day,
              Date.parse("#{year}-#{month}-#{r[1]}").end_of_day
            ]
          end
        elsif frequency == 'month'
          (0..4).map do |i|
            [origin.beginning_of_month - i.month, origin.end_of_month - i.month]
          end
        else
          nil
        end

      return [] unless groups

      groups.map do |group|
        Budgets::Tracking.new(
          user: current_user,
          range_start: group[0],
          range_end: group[1],
          grouping: grouping
        ).data
      end
    end
  end
end

module Resolvers
  class BudgetTracking < BaseResolver
    type Types::BudgetTrackingType, null: true

    argument :day,
             Integer,
             required: false,
             description: 'The day number being queried (necessary for weekly)'
    argument :month,
             Integer,
             required: true,
             description: 'The month number being queried'
    argument :year,
             Integer,
             required: true,
             description: 'The year number being queried'
    argument :frequency, String, required: true, description: 'week or month'
    argument :grouping,
             String,
             required: false,
             description:
               'The grouping of categories the segment is for. One of all, spend, deposit, transfer.'
    argument :account_id, ID, required: false

    def resolve(
      day: 1,
      month:,
      year:,
      grouping: 'spend',
      frequency:,
      account_id: nil
    )
      return nil unless current_user
      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.accounts.last
        end
      return nil unless account && account.first_debited_at

      # if we're within the first 7 days since the account was debited
      account_within_initial =
        Time.now.utc < (account.first_debited_at + 7.days)
      return nil if account_within_initial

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

      range_start = nil
      range_end = nil

      if frequency == 'day'
        range_start = origin.beginning_of_day
        range_end = origin.end_of_day
      elsif frequency == 'week'
        week_range = week_days.select { |r| day >= r[0] && day <= r[1] }.first
        return nil unless week_range
        range_start =
          Date.parse("#{year}-#{month}-#{week_range[0]}").beginning_of_day
        range_end = Date.parse("#{year}-#{month}-#{week_range[1]}").end_of_day
      elsif frequency == 'month'
        range_start = origin.beginning_of_month
        range_end = origin.end_of_month
      end

      return nil unless range_start && range_end

      Budgets::Tracking.new(
        user: current_user,
        range_start: range_start,
        range_end: range_end,
        grouping: grouping,
        appended_opts: {
          frequency: frequency
        },
        account: account
      ).data
    end
  end
end

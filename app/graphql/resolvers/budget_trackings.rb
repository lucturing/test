module Resolvers
  class BudgetTrackings < BaseResolver
    type [Types::BudgetTrackingType], null: true

    argument :day,
             Integer,
             required: false,
             description: 'The day of the month being queried'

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
      return [] unless current_user

      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end
      return [] unless account&.first_debited_at

      # if we're within the first 7 days since the account was debited
      # account_within_initial =
      #   Time.now.utc < (account.first_debited_at + 7.days)

      # freq = account_within_initial ? 'day' : frequency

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
        if frequency == 'day'
          from = origin - 6.days
          sets = []
          while from <= origin
            sets << [from.beginning_of_day, from.end_of_day]
            from += 1.day
          end
          sets
        elsif frequency == 'week'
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
          grouping: grouping,
          appended_opts: {
            frequency: frequency
          },
          account: account
        ).data
      end
    end
  end
end

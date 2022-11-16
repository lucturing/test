module CategoryTrackings
  class Tracker
    THRESHOLD_PERC = 80
    NOTIF_LIMIT = 3

    attr_reader :user,
                :account,
                :category,
                :week_event,
                :month_event,
                :origin,
                :weekly_tracking,
                :monthly_tracking

    def initialize(user:, category:, account: nil)
      @user = user
      @category = category
      @account = account
      @origin = Date.current
      @weekly_tracking = category.category_trackings.weekly.first
      @monthly_tracking = category.category_trackings.monthly.first
    end

    def process
      return false
      # unless user && user.cohort_features.include?('category_threshold_notif')
      #   return false
      # end
      # if weekly_tracking
      #   unless scoped_events_between(scope: 'week').count >= NOTIF_LIMIT
      #     handle_weekly
      #   end
      # end
      # if monthly_tracking
      #   unless scoped_events_between(scope: 'month').count >= NOTIF_LIMIT
      #     handle_monthly
      #   end
      # end
    end

    def handle_weekly
      return unless weekly_tracking
      return if weekly_tracking.amount_in_cents.zero?

      trans_query =
        Budgets::Tracking.new(
          user: user,
          range_start: this_week_range[0].beginning_of_day,
          range_end: this_week_range[1].end_of_day,
          grouping: :spend
        )

      # needs to multiply by -1 as category tracking amount is a positive integer
      amount = trans_query.trans_amount_for(weekly_tracking.category) * -1
      return unless amount.to_i > 0
    end

    def handle_monthly
      return unless monthly_tracking
      return if monthly_tracking.amount_in_cents.zero?

      trans_query =
        Budgets::Tracking.new(
          user: user,
          range_start: origin.beginning_of_month,
          range_end: origin.end_of_month,
          grouping: :spend
        )

      # needs to multiply by -1 as category tracking amount is a positive integer
      amount = trans_query.trans_amount_for(monthly_tracking.category) * -1
      return unless amount.to_i > 0
    end

    def scoped_events_between(scope:)
      day1 = scope == 'week' ? this_week_range[0] : origin.beginning_of_month
      day2 = scope == 'week' ? this_week_range[1] : origin.end_of_month

      # disabled
      ActivityEvent.none
    end

    def week_groupings
      if origin.month == 2
        [[1, 7], [8, 14], [15, 21], [22, origin.end_of_month.day]]
      else
        [[1, 7], [8, 14], [15, 21], [22, 28], [29, origin.end_of_month.day]]
      end
    end

    def this_week_range
      @this_week_range ||=
        week_groupings
          .select do |group|
            after_first =
              origin.to_date >=
                Date.parse("#{origin.year}-#{origin.month}-#{group[0]}")
            before_second =
              origin.to_date <=
                Date.parse("#{origin.year}-#{origin.month}-#{group[1]}")
            after_first && before_second
          end
          .map do |r|
            [
              Date.parse("#{origin.year}-#{origin.month}-#{r[0]}"),
              Date.parse("#{origin.year}-#{origin.month}-#{r[1]}")
            ]
          end
          .first
    end
  end
end

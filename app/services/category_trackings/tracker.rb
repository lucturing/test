module CategoryTrackings
  class Tracker
    THRESHOLD_PERC = 80

    attr_reader :user, :transaction, :week_event, :month_event, :origin

    def initialize(user:, transaction:)
      @user = user
      @transaction = transaction
      @origin = Time.now.utc
    end

    def process
      handle_weekly
      handle_mo nthly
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
        week_groupings.select do |group|
          after_first =
            origin >= Date.parse("#{origin.year}-#{origin.month}-#{group[0]}")
          before_second =
            origin <= Date.parse("#{origin.year}-#{origin.month}-#{group[1]}")
          after_first && before_second
        end.map do |r|
          [
            Date.parse("#{origin.year}-#{origin.month}-#{r[0]}"),
            Date.parse("#{origin.year}-#{origin.month}-#{r[1]}")
          ]
        end.first
    end

    def handle_weekly
      tracking = transaction.category.category_trackings.weekly.first
      return unless tracking
      if events_between(this_week_range[0], this_week_range[1]).count >= 3
        return
      end

      amount =
        Budgets::Tracking.new(
          user: user,
          range_start: day1.beginning_of_day,
          range_end: day2.end_of_day,
          grouping: :spend
        ).trans_amount_for(tracking.category)

      return unless amount.to_i > 0

      perc = ((amount.to_f / tracking.amount_in_cents) * 100).round

      if perc >= THRESHOLD_PERC
        @week_event =
          ActivityEvent.create(
            user: user,
            event: Activity::CategoryTrackings::WeekThresholdWarning::EVENT,
            meta: { id: tracking.id, perc: perc, amount_in_cents: amount }
          )
      end
    end

    def handle_monthly; end

    def events_between(day1, day2)
      ActivityEvent.where(
        user: user,
        event: Activity::CategoryTrackings::WeekThresholdWarning::EVENT,
        created_at: day1..day2
      )
    end
  end
end

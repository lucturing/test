module RecurringItemStreams
  module PaycheckQualifiers
    # monthly is bound to 1 day # a month
    # because its day # bound, if the day falls on a weekend/holiday
    # payroll is usually run the prior business day.

    class Monthly < Base
      DAY_BUFFER = 4 #holidays and weekends

      # doesnt qualify if we have 1 date only
      def qualifies?
        dates.present? && dates.count > 1 && fits_date_distance?
      end

      def fits_date_distance?
        i = 0
        match_set = []

        while i < dates.length
          expected = dates[i] + 1.month
          if dates[i + 1]
            match_set <<
              dates[i + 1].between?(
                expected - DAY_BUFFER.days,
                expected + DAY_BUFFER.days
              )
          end
          i += 1
        end

        match_set.uniq == [true]
      end

      def projected_next_day
        schedule.first
      end

      def schedule
        return @schedule if @schedule
        d =
          if day_distribution.keys.include?(1)
            d = dates.last
            d += 1.day while d.day != 1
            d
          elsif dates.last ==
                adjust_for_banking_days(dates.last.end_of_month.to_date)
            adjust_for_banking_days((dates.last + 1.month).end_of_month)
          else
            adjust_for_banking_days(dates.last + 1.month)
          end
        @schedule =
          RecurringSchedule
            .new(
              obj:
                OpenStruct.new(
                  frequency: 'monthly',
                  day_one: d.day,
                  month_one: d.month,
                  starts_on: d
                )
            )
            .list(limit: 6.months.from_now)
            .map { |d| adjust_for_banking_days(d).to_date }
      end
    end
  end
end

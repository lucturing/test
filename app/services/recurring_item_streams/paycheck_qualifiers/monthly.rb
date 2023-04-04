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
        if day_distribution.keys.include?(1)
          # if this ever happened on the first of the month
          # we can assume its always the first of the month
          # because occurrence on another day is b/c of bank day
          # adjustments.
          first = dates.last
          first += 1.day while first.day != 1
          d = (first + 1.month).beginning_of_month.to_date
          d += 1.month while d < Date.current
          adjust_for_banking_days(d)
        elsif dates.last ==
              adjust_for_banking_days(dates.last.end_of_month.to_date)
          # if the last occurrence date is the end of the month (adjusted)
          # then assume its going to be the last day of the next month (adjusted)
          adjust_for_banking_days((dates.last + 1.month).end_of_month)
        else
          adjust_for_banking_days(dates.last + 1.month)
        end
      end
    end
  end
end

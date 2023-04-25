module RecurringItemStreams
  module PaycheckQualifiers
    # every other week is typically bound to a _day_ of the week, e.g. Friday
    # its typically only ever Mon-Fri and doesnt include weekends.
    # That day _could_ be a holiday however.
    class EveryOtherWeek < Base
      DAY_BUFFER = 1

      # qualifies if we have 1 date and it doesnt fall in expected set
      def qualifies?
        return false unless dates.present?
        if dates.count == 1
          expected_dates =
            SemiMonthly.new(trans: trans).eligible_payroll_dates_for_set

          # if its on a a semi monthly date, assume its semi monthly and not
          # every other week
          return !expected_dates.include?(dates.last)
        end

        fits_date_distance?
      end

      def fits_date_distance?
        i = 0
        match_set = []

        while i < dates.length
          expected = dates[i] + 2.weeks

          if dates[i + 1]
            match_set <<
              dates[i + 1].between?(expected - DAY_BUFFER.days, expected)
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
        scheduler =
          RecurringSchedule.new(
            obj:
              OpenStruct.new(
                frequency: 'every_other_week',
                # scheduler expects wday as 1-7, not 0-6
                day_one: dates.last.wday + 1,
                starts_on: dates.last
              )
          )
        @schedule = scheduler.list(limit: 6.months.from_now)
      end
    end
  end
end

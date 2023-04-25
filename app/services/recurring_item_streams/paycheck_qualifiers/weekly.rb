module RecurringItemStreams
  module PaycheckQualifiers
    # weekly is typically bound to a _day_ of the week, e.g. Friday
    # its typically only ever Mon-Fri and doesnt include weekends.
    # That day _could_ be a holiday however.
    class Weekly < Base
      DAY_BUFFER = 1

      # never qualifies for 1 date
      def qualifies?
        return false unless dates.count > 1

        fits_date_distance?
      end

      def fits_date_distance?
        i = 0
        match_set = []

        while i < dates.length
          expected = dates[i] + 1.week
          if dates[i + 1]
            match_set <<
              dates[i + 1].between?(expected - DAY_BUFFER.days, expected)
          end
          i += 1
        end
        if match_set.uniq == [true]
          # fits exact weekly space
          true
        elsif match_set.select { |v| v }.count.to_f / match_set.count > 0.75
          # atleast 75% are on week schedule
          true
        else
          false
        end
      end

      def projected_next_day
        schedule.first
      end

      def schedule
        return @schedule if @schedule
        d = dates.last + 1.week
        d += 1.week while d <= Date.current
        @schedule =
          RecurringSchedule
            .new(
              obj:
                OpenStruct.new(
                  frequency: 'weekly',
                  day_one: d.wday + 1,
                  month_one: d.month,
                  starts_on: d
                )
            )
            .list(limit: 6.months.from_now)
      end
    end
  end
end

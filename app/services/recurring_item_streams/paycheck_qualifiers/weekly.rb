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

      def projected_next_day
        d = dates.last + 1.week
        d += 1.week while d <= Date.current
        d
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

        match_set.uniq == [true]
      end
    end
  end
end

module RecurringItemStreams
  module PaycheckQualifiers
    # every other week is typically bound to a _day_ of the week, e.g. Friday
    # its typically only ever Mon-Fri and doesnt include weekends.
    # That day _could_ be a holiday however.
    class EveryOtherWeek < Base
      DAY_BUFFER = 1

      def qualifies?
        return false unless trans.present?
        if trans.count == 1
          if !trans.first.occurred_at.day.in?(
               [1, 15, trans.first.occurred_at.end_of_month.day]
             )
            return true
          elsif trans.first.occurred_at.friday?
            return true
          else
            return false
          end
        end

        fits_date_distance?
      end

      def fits_date_distance?
        i = 0
        match_set = []
        sorted = trans.sort(&:occurred_at)

        while i < sorted.length
          expected = sorted[i].occurred_at + 2.weeks
          expected_range = [expected - DAY_BUFFER.days, expected]
          match_set << sorted[i + 1].occurred_at.between?(expected_range)
        end

        match_set.uniq == [TRUE]
      end
    end
  end
end

module RecurringItemStreams
  module PaycheckQualifiers
    # monthly is bound to 1 day # a month
    # because its day # bound, if the day falls on a weekend/holiday
    # payroll is usually run the prior business day.

    class Monthly < Base
      DAY_BUFFER = 4 #holidays and weekends

      def qualifies?
        trans.present? && trans.count > 1 && fits_date_distance?
      end

      def qualified_monthly_date_distance?
        i = 0
        match_set = []
        sorted = trans.sort(&:occurred_at)

        while i < sorted.length
          expected = sorted[i].occurred_at + 1.month
          expected_range = [
            expected - DAY_BUFFER.days,
            expected + DAY_BUFFER.days
          ]
          match_set << sorted[i + 1].occurred_at.between?(expected_range)
        end

        match_set.uniq == [TRUE]
      end
    end
  end
end

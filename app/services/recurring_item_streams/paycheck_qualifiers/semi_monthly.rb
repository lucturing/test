module RecurringItemStreams
  module PaycheckQualifiers
    # semi monthly is bound to a 2 days a month. typically
    # the 1st and 15th or the 15th and the last day of the month
    # because its day # bound, if the day falls on a weekend/holiday
    # payroll is usually run the prior business day.
    class SemiMonthly < Base
      def qualifies?
        return false unless trans.present?
        if trans.count == 1
          return(
            eligible_payroll_dates_for(trans.first).include?(
              trans.first.occurred_at.to_date
            )
          )
        end

        fits_schedule?
      end

      def fits_schedule?
        first = trans.last(2).first
        last = trans.last(2).last

        first_set = eligible_payroll_dates_for(first)
        last_set = eligible_payroll_dates_for(last)

        first_set.include?(first) && last_set.include?(last)
      end

      def eligible_payroll_dates_for(tx)
        eligible_set = []
        [1, 15, d.end_of_month.day].map do |day_num|
          d =
            Date.parse(
              "#{tx.occurred_at.year}-#{tx.occurred_at.month}-#{day_num}"
            )
          d -= 1.day while d.on_weekend? || d.to_date.bank_holiday?
          eligible_set << d
        end

        eligible_set
      end

      def day_distribution
        return @dist if @dist
        @dist = Hash.new(0)
        trans
          .map(&:occurred_at)
          .map(&:day)
          .map { |d| dist.has_key?(d) ? dist[d] += 1 : dist[d] = 1 }
          .sort_by { |k, v| -v }
          .to_h
        @dist
      end

      def projected_next_day
        d = trans.last.occurred_at.to_date
        if dist.values.uniq.count > 2
          target =
            dist.values.first == d.day ? dist.values.second : dist.values.first

          d += 1.day while d.day != target

          return d
        end

        last_biz_day_of_month = d.end_of_month
        while last_biz_day_of_month.on_weekend? ||
                last_biz_day_of_month.to_date.bank_holiday?
          last_biz_day_of_month -= 1.day
        end
        mid_biz_day_of_month = Date.parse("#{d.year}-#{d.month}-15")
        while mid_biz_day_of_month.on_weekend? ||
                mid_biz_day_of_month.to_date.bank_holiday?
          mid_biz_day_of_month -= 1.day
        end

        if mid_biz_day_of_month == d
          # last paycheck was mid month, so assume last day of month
          d.end_of_month
        else
          # last paycheck was on the end of month, whether thats
          # intentional because its supposed to be on the last day of the month
          # or whether its supposed to be on the first day of the month but that
          # follows on a holiday or weekend. Either way we dont care, the next
          # expected date would be the 15th.
          Date.parse("#{(d + 1.month).year}-#{(d + 1.month).month}-15")
        end
      end
    end
  end
end

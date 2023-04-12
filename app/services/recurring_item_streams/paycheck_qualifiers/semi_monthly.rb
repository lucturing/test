module RecurringItemStreams
  module PaycheckQualifiers
    # semi monthly is bound to a 2 days a month. typically
    # the 1st and 15th or the 15th and the last day of the month
    # because its day # bound, if the day falls on a weekend/holiday
    # payroll is usually run the prior business day.
    class SemiMonthly < Base
      # qualifies if we have 1 date and it falls in expected set
      def qualifies?
        return false unless dates.present?
        if dates.count == 1
          return eligible_payroll_dates_for_set.include?(dates.first)
        end

        fits_schedule?
      end

      def fits_schedule?
        first = dates.last(2).first
        last = dates.last(2).last

        set = eligible_payroll_dates_for_set
        set.include?(first) && set.include?(last)
      end

      def eligible_payroll_dates_for_set
        if @eligible_payroll_dates_for_set
          return @eligible_payroll_dates_for_set
        end
        eligible_set = []
        months = dates.map(&:beginning_of_month).uniq
        months.map do |month|
          [1, 15, 16, month.end_of_month.day].map do |day_num|
            eligible_set <<
              adjust_for_banking_days(
                Date.new(month.year, month.month, day_num)
              )
          end
        end

        @eligible_payroll_dates_for_set = eligible_set.uniq
      end

      def projected_next_day
        d = dates.last
        if day_distribution.values.uniq.count > 2
          target =
            if day_distribution.values.first == d.day
              day_distribution.values.second
            else
              day_distribution.values.first
            end

          d += 1.day while d.day != target

          return d
        end

        last_biz_day_of_month = adjust_for_banking_days(d.end_of_month)
        mid_biz_day_of_month =
          adjust_for_banking_days(Date.parse("#{d.year}-#{d.month}-15"))

        if mid_biz_day_of_month == d
          # last paycheck was mid month, so assume last day of month (adjusted)
          # for business days
          adjust_for_banking_days(d.end_of_month).to_date
        else
          # last paycheck was on the end of month, whether thats
          # intentional because its supposed to be on the last day of the month
          # or whether its supposed to be on the first day of the month but that
          # follows on a holiday or weekend. Either way we dont care, the next
          # expected date would be the 15th.
          adjust_for_banking_days(
            Date.new((d + 1.month).year, (d + 1.month).month, 15)
          ).to_date
        end
      end
    end
  end
end

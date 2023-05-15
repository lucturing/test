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

      def derived_schema
        d = dates.last
        last_biz_day_of_month = adjust_for_banking_days(d.end_of_month)
        mid_biz_day_of_month =
          adjust_for_banking_days(Date.parse("#{d.year}-#{d.month}-15")).day
        mid_biz_day_of_month_alt =
          adjust_for_banking_days(Date.parse("#{d.year}-#{d.month}-16")).day

        if day_distribution.include?(1)
          { day_one: 1, day_two: 15 }
        elsif [mid_biz_day_of_month, mid_biz_day_of_month_alt].include?(d.day)
          { day_one: mid_biz_day_of_month == d.day ? 15 : 16, day_two: 31 }
        else
          last_biz_day_of_month == d
          { day_one: 15, day_two: 31 }
        end
      end

      def projected_next_day
        schedule.first
      end

      def schedule
        return @schedule if @schedule
        schema = derived_schema
        scheduler =
          RecurringSchedule.new(
            obj:
              OpenStruct.new(
                frequency: 'semi_monthly',
                day_one: schema[:day_one],
                day_two: schema[:day_two],
                starts_on: dates.last
              )
          )

        @schedule =
          scheduler
            .list(limit: 6.months.from_now)
            .map { |d| adjust_for_banking_days(d).to_date }
      end
    end
  end
end

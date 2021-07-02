module Bills
  class Schedule
    attr_reader :bill

    delegate :frequency,
             :day_one,
             :day_two,
             :month_one,
             :month_two,
             :starts_on,
             to: :bill

    def initialize(bill:)
      @bill = bill
    end

    def date_one
      d = frequency == 'onetime' ? Date.current : starts_on
      d += modifier while d < Date.current

      if frequency.in? %w[weekly every_other_week]
        # day one is 1-7. wday is 0-6
        d += 1.day while d.wday != (day_one - 1)
        d
      elsif frequency.in?(%w[monthly semi_monthly]) && !month_one
        if d.month == 2 && day_one > 28
          d += 1.day while d.day != 28
        else
          d += 1.day while d.day != day_one
        end
        d
      else
        return nil unless month_one && day_one
        d =
          begin
            Date.parse("#{d.year}-#{month_one}-#{day_one}")
          rescue ArgumentError
            if d.month == 2 && day_one >= 28
              Date.parse("#{d.year}-#{month_one}-28")
            else
              Date.parse("#{d.year}-#{month_one}-#{day_one - 1}")
            end
          end
      end

      d = d <= Date.today ? d + modifier : d
    end

    def date_two
      return nil unless frequency.in? %w[semi_monthly semi_yearly]
      return nil unless day_two
      d = starts_on
      d =
        if frequency.in?(%w[semi_monthly])
          Date.parse("#{d.year}-#{d.month}-#{day_two}")
          begin
            Date.parse("#{d.year}-#{d.month}-#{day_two}")
          rescue ArgumentError
            if d.month == 2 && day_two >= 28
              Date.parse("#{d.year}-#{d.month}-28")
            else
              Date.parse("#{d.year}-#{d.month}-#{day_two - 1}")
            end
          end
        else
          Date.parse("#{d.year}-#{month_two}-#{day_two}")
          begin
            Date.parse("#{d.year}-#{month_two}-#{day_two}")
          rescue ArgumentError
            if d.month == 2 && day_two >= 28
              Date.parse("#{d.year}-#{d.month}-28")
            else
              Date.parse("#{d.year}-#{d.month}-#{day_two - 1}")
            end
          end
        end
      d = d <= Date.today ? d + modifier : d
      d
    end

    def modifier
      @modifier ||=
        case frequency
        when 'weekly'
          1.week
        when 'every_other_week'
          2.weeks
        when 'semi_monthly'
          1.month
        when 'monthly'
          1.month
        when 'every_other_month'
          2.months
        when 'quarterly'
          3.months
        when 'semi_yearly'
          1.year
        when 'yearly'
          1.year
        else
          0.days
        end
    end

    def next_date
      if frequency == 'onetime'
        date_one < Date.today ? nil : date_one
      else
        list.reject { |d| d <= Date.today }[0]
      end
    end

    def list(limit: 1.year.from_now)
      return [date_one] if frequency == 'onetime'

      dates = []
      adjusted_limit =
        if frequency == 'semi_yearly'
          2.years.from_now
        elsif frequency == 'yearly'
          10.years.from_now
        else
          limit
        end

      if frequency.in? %w[semi_monthly semi_yearly]
        d = date_one
        d2 = date_two

        while d <= adjusted_limit
          dates << d
          d += modifier
          dates << d2 if d2 <= adjusted_limit
          d2 += modifier
        end
      else
        d = date_one
        while d <= adjusted_limit
          dates << d
          d += modifier
        end
      end

      dates.sort
    end
  end
end

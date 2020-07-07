module RecurringTransfers
  class Schedule
    attr_reader :recurring_transfer

    alias xfer recurring_transfer

    delegate :frequency,
             :day_one,
             :day_two,
             :month_one,
             :month_two,
             :starts_at,
             to: :xfer

    def initialize(recurring_transfer:)
      @recurring_transfer = recurring_transfer
    end

    def date_one
      if frequency.in? %w[weekly every_other_week]
        d = starts_at.to_date
        # day one is 1-7. wday is 0-6
        d += 1.day while d.wday != (day_one - 1)
        d
      else
        return nil unless month_one && day_one
        Date.parse("#{xfer.created_at.year}-#{month_one}-#{day_one}")
      end
    end

    def date_two
      return nil unless frequency.in? %w[semi_monthly semi_yearly]
      return nil unless month_two && day_two
      Date.parse("#{xfer.created_at.year}-#{month_two}-#{day_two}")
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
        when 'semi_yearly'
          1.year
        when 'yearly'
          1.year
        end
    end

    def next_date
      if frequency == 'onetime'
        date_one < Date.today ? nil : date_one
      else
        list.reject { |d| d < Date.today }[0]
      end
    end

    def list(limit: 1.year.from_now)
      dates = []

      if frequency == 'onetime'
        dates << date_one
      elsif frequency.in? %w[weekly every_other_week monthly yearly]
        d = date_one
        while d <= limit
          dates << d
          d += modifier
        end
      elsif frequency.in? %w[semi_monthly semi_yearly]
        d = date_one
        d2 = date_two

        while d <= limit
          dates << d
          d += modifier
          dates << d2 if d2 <= limit
          d2 += modifier
        end
      end

      dates
    end
  end
end

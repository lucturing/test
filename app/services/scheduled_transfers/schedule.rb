module ScheduledTransfers
  class Schedule
    attr_reader :scheduled_transfer

    alias xfer scheduled_transfer

    delegate :frequency, :day_one, :day_two, :month_one, :month_two, to: :xfer

    def initialize(scheduled_transfer:)
      @scheduled_transfer = scheduled_transfer
    end

    def date_one
      Date.parse("#{Time.now.utc.year}-#{month_one}-#{day_one}")
    end

    def date_two
      Date.parse("#{Time.now.utc.year}-#{month_two}-#{day_two}")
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

    def list(limit: 1.year.from_now)
      dates = []
      if frequency == 'onetime'
        dates << date_one
      elsif frequency.in? ['weekly', 'every_other_week', 'monthly, yearly']
        d = date_one
        while d <= limit
          dates << d
          d += modifier
        end
      elsif frequency.in? %w[semi_monthly semi_yearly]
        d = date_one
        d2 = date_two

        while d <= limit && d2 <= limit
          dates << d
          d += modifier
          dates << d2
          d2 += modifier
        end
      end

      dates
    end
  end
end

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
      d = starts_at
      d = d + modifier while d < Time.now.utc unless frequency == 'onetime'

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
      d = d < Date.today ? d + modifier : d
      (
        DateTime.parse(
          "#{d.strftime('%Y-%m-%d')} #{Treasury::Ach::TIME_WINDOW}"
        ) - Transfers::Processor::HOURS_BEFORE_TP_BATCH.hours
      ).to_time
    end

    def date_two
      return nil unless frequency.in? %w[semi_monthly semi_yearly]
      return nil unless day_two
      d = starts_at < Time.now.utc ? Time.now.utc : starts_at
      d =
        if frequency.in?(%w[semi_monthly])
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
      d = d < Date.today ? d + modifier : d
      (
        DateTime.parse(
          "#{d.strftime('%Y-%m-%d')} #{Treasury::Ach::TIME_WINDOW}"
        ) - Transfers::Processor::HOURS_BEFORE_TP_BATCH.hours
      ).to_time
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
        else
          0.days
        end
    end

    def next_date
      if frequency == 'onetime'
        date_one < Time.now.utc ? nil : date_one
      else
        if recurring_transfer.transfer_type == :book
          # allow books to return "today" because we need the date to be accurate for instant processing
          list.reject { |d| d.to_date < Date.today }[0]
        else
          list.reject { |d| d < Time.now.utc }[0]
        end
      end
    end

    def date_after_next
      if frequency == 'onetime'
        date_one < Time.now.utc ? nil : date_one
      else
        if recurring_transfer.transfer_type == :book
          # allow books to return "today" because we need the date to be accurate for instant processing
          list.reject { |d| d.to_date < Date.today }
        else
          list.reject { |d| d < Time.now.utc }
        end[
          1
        ]
      end
    end

    def list(limit: 1.year.from_now)
      dates = []
      adjusted_limit =
        frequency.in?(%w[yearly semi_yearly]) ? 5.years.from_now : limit

      if frequency == 'onetime'
        dates << date_one
      elsif frequency.in? %w[weekly every_other_week monthly yearly]
        d = date_one
        while d <= adjusted_limit
          dates << d
          d += modifier
        end
      elsif frequency.in? %w[semi_monthly semi_yearly]
        d = date_one
        d2 = date_two

        while d <= adjusted_limit
          dates << d
          d += modifier
          dates << d2 if d2 <= adjusted_limit
          d2 += modifier
        end
      end

      dates.sort
    end
  end
end

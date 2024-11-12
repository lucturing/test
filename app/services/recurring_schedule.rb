class RecurringSchedule
  attr_reader :obj, :exclude_today, :use_prior_business_day

  def self.modifier_for_frequency(freq)
    case freq
    when 'weekly'
      1.week
    when 'daily'
      1.day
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
    end
  end

  delegate :frequency,
           :day_one,
           :day_two,
           :month_one,
           :month_two,
           :starts_on,
           to: :obj

  def initialize(obj:, exclude_today: false, use_prior_business_day: false)
    @obj = obj
    @exclude_today = exclude_today
    @use_prior_business_day = use_prior_business_day
  end

  def modifier
    @modifier ||= self.class.modifier_for_frequency(frequency)
  end

  def starts_on_base
    if frequency == 'onetime'
      begin
        return Date.parse("#{starts_on.year}-#{month_one}-#{day_one}")
      rescue ArgumentError
        starts_on
      end
    end
    starts_on
  end

  # This isnt relevant to today, its the first occurrence date from the starts_at
  def date_one
    d = starts_on_base

    return d if frequency.in?(%w[onetime daily])

    last_day_of_month = d.end_of_month.day
    if frequency.in? %w[weekly every_other_week]
      # day one is 1-7. wday is 0-6. This ternary protects against an
      # infinite loop in the case where day_one gets manually set to 0
      wday = day_one - 1 < 0 ? 6 : day_one - 1
      raise Exception, 'wday is out of range' unless wday.between?(0, 6)

      d += 1.day while d.wday != wday
    elsif frequency.in?(%w[monthly semi_monthly])
      return nil unless day_one

      if d.month == 2 && day_one > last_day_of_month
        d += 1.day while d.day != last_day_of_month
      elsif day_one > last_day_of_month
        d = d.end_of_month
      else
        d += 1.day while d.day != day_one
      end
    else
      return nil unless month_one && day_one

      d =
        begin
          Date.parse("#{d.year}-#{month_one}-#{day_one}")
        rescue ArgumentError
          if d.month == 2 && day_one >= last_day_of_month
            Date.parse("#{d.year}-#{month_one}-#{last_day_of_month}")
          else
            Date.parse("#{d.year}-#{month_one}-#{day_one - 1}")
          end
        end
    end
    d
  end

  # This isnt relevant to today, its the first occurrence date from the starts_at
  def date_two
    return nil unless frequency.in? %w[semi_monthly semi_yearly]
    return nil unless day_two

    d = starts_on_base
    last_day_of_month = d.end_of_month.day
    if frequency.in?(%w[semi_monthly])
      begin
        Date.parse("#{d.year}-#{d.month}-#{day_two}")
      rescue ArgumentError
        if d.month == 2 && day_two >= last_day_of_month
          Date.parse("#{d.year}-#{d.month}-#{last_day_of_month}")
        else
          Date.parse("#{d.year}-#{d.month}-#{day_two - 1}")
        end
      end
    else
      begin
        Date.parse("#{d.year}-#{month_two}-#{day_two}")
      rescue ArgumentError
        if d.month == 2 && day_two >= last_day_of_month
          Date.parse("#{d.year}-#{d.month}-#{last_day_of_month}")
        else
          Date.parse("#{d.year}-#{d.month}-#{day_two - 1}")
        end
      end
    end
  end

  def next_date
    d =
      if frequency == 'onetime'
        date_one < Date.current ? nil : date_one
      else
        list[0]
      end
    use_prior_business_day ? adjust_for_banking_days(d) : d
  end

  def date_after_next
    d =
      if frequency == 'onetime'
        date_one < Date.current ? nil : date_one
      else
        list[1]
      end
    use_prior_business_day ? adjust_for_banking_days(d) : d
  end

  def date_after(date: Date.current)
    d =
      if frequency == 'onetime'
        date_one < date ? nil : date_one
      else
        list.find { |d| d > date }
      end
    use_prior_business_day ? adjust_for_banking_days(d) : d
  end

  def list(limit: nil)
    full_list(limit:)
      .reject { |d| exclude_today ? d <= Date.current : d < Date.current }
      .sort
  end

  def full_list(limit: nil)
    dates = []

    adjusted_limit =
      if limit
        limit
      elsif frequency == 'semi_yearly'
        2.years.from_now
      elsif frequency == 'yearly'
        10.years.from_now
      elsif date_one && date_one > 6.months.from_now
        2.years.from_now
      else
        1.year.from_now
      end

    if starts_on_base && adjusted_limit < starts_on_base
      adjusted_limit = starts_on_base + 1.year
    end

    if frequency.in? %w[semi_monthly semi_yearly]
      d = date_one
      d2 = date_two
      while d <= adjusted_limit
        dates << d
        d += modifier

        while day_one >= d.end_of_month.day && day_one > d.day &&
              d.day != d.end_of_month.day
          d += 1.day
        end
        dates << d2 if d2 <= adjusted_limit
        d2 += modifier
        while day_two >= d.end_of_month.day && day_two > d2.day &&
              d2.day != d2.end_of_month.day
          d2 += 1.day
        end
      end
    elsif frequency == 'onetime'
      dates << date_one
    elsif frequency == 'daily'
      d = date_one
      while d <= adjusted_limit
        dates << d
        d += 1.day
      end
    else
      d = date_one
      while modifier && d <= adjusted_limit
        dates << d
        d += modifier
        while day_one >= d.end_of_month.day && day_one > d.day &&
              d.day != d.end_of_month.day
          d += 1.day
        end
      end
    end
    if use_prior_business_day
      dates.sort.map { |d| adjust_for_banking_days(d).to_date }
    else
      dates.sort
    end
  end

  def adjust_for_banking_days(date)
    d = date
    return d unless d

    d -= 1.day while d.on_weekend? || d.bank_holiday?
    d
  end
end

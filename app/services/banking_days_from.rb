class BankingDaysFrom
  def initialize(from: nil, days_to_add: 0, historical: false)
    @from = from
    @days_to_add = days_to_add
    @historical = historical
  end

  def calculate
    banking_days_from(
      base: historical ? from : adjusted_from,
      days_to_add: days_to_add
    )
  end

  def adjusted_from
    if from <= Treasury::Utils.next_standard_time.to_date
      Treasury::Utils.next_standard_time.to_date
    else
      next_valid_day(from)
    end
  end

  private

  attr_reader :from, :days_to_add, :historical

  def next_valid_day(t)
    t += 1.day while t.saturday? || t.sunday? || t.to_date.bank_holiday?
    t
  end

  def previous_valid_day(t)
    t -= 1.day while is_day_ineligible?(t)
    t
  end

  def is_day_ineligible?(t)
    t.saturday? || t.sunday? || t.to_date.bank_holiday?
  end

  def banking_days_from(base:, days_to_add:)
    d = next_valid_day(base)
    d2 = days_to_add
    if d2 > 0
      while d2 > 0
        d = next_valid_day(d + 1.day)
        d2 -= 1
      end
    elsif d2 < 0
      while d2 < 0
        d = previous_valid_day(d - 1.day)
        d2 += 1
      end
    end
    d
  end
end

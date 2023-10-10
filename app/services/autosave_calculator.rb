class AutosaveCalculator
  attr_reader :target_date, :frequency, :amount_in_cents

  def initialize(target_date:, frequency:, amount_in_cents:)
    @target_date = target_date
    @frequency = frequency
    @amount_in_cents = amount_in_cents
  end

  def amount_in_cents_per_instance
    # always round up
    begin
      (amount_in_cents.to_f / instance_count).ceil
    rescue FloatDomainError
      amount_in_cents
    end
  end

  def instance_count
    RecurringSchedule
      .new(
        obj:
          OpenStruct.new(
            day_one:
              if frequency.in?(%w[weekly every_other_week])
                Date.today.wday
              else
                Date.today.day
              end,
            day_two:
              if frequency.in?(%w[weekly every_other_week])
                Date.tomorrow.wday
              else
                Date.tomorrow.day
              end,
            month_one: Date.today.month,
            month_two: Date.tomorrow.month,
            frequency: frequency,
            starts_on: Date.today
          )
      )
      .list(limit: target_date)
      .count
  end
end

module SchedulingValidations
  def validate_frequency
    if obj.frequency == 'daily' &&
         (from_type == 'Counterparty' || to_type == 'Counterparty')
      @errors << {
        field: 'frequency',
        error: 'You cant have a daily transfer with a linked account.'
      }
    end
  end

  def validate_schedule
    freq = obj.frequency

    unless freq.present?
      @errors << { field: 'frequency', error: 'must be present' }
    end

    validate_range(
      field: :day_one,
      range_start: 1,
      range_end: freq.in?(%w[weekly every_other_week]) ? 7 : 31
    ) # always validate day one.

    return if @errors.present?

    if freq == 'semi_monthly'
      validate_range(field: :day_two, range_start: 1, range_end: 31)
    elsif freq == 'semi_yearly'
      validate_range(field: :day_two, range_start: 1, range_end: 31)
      validate_range(field: :month_one, range_start: 1, range_end: 12)
      validate_range(field: :month_two, range_start: 1, range_end: 12)
    elsif freq.in? %w[yearly quarterly]
      validate_range(field: :month_one, range_start: 1, range_end: 12)
    end
    self
  end

  def validate_range(field:, range_start:, range_end:)
    if obj.send(field).present?
      unless obj.send(field).between?(range_start, range_end)
        @errors << {
          field: field.to_s,
          error: "must be between #{range_start} and #{range_end}"
        }
      end
    else
      @errors << { field: field.to_s, error: 'must be present' }
    end
  end
end

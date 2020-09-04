module TransferrableValidations
  include ApplicationHelper

  OBJ_TYPE_ERRORS = {
    from_id: { field: 'from_id', error: 'could not be found' },
    from_type: { field: 'from_type', error: 'is not valid for transfers' },
    to_id: { field: 'to_id', error: 'could not be found' },
    to_type: { field: 'to_type', error: 'is not valid for transfers' }
  }

  def validate_from
    if valid_type(type: from_type)
      unless obj_for_type(type: from_type, id: from_id).present?
        @errors << OBJ_TYPE_ERRORS[:from_id]
      end
    else
      @errors << OBJ_TYPE_ERRORS[:from_type]
    end
  end

  def validate_to
    if valid_type(type: to_type)
      unless obj_for_type(type: to_type, id: to_id).present?
        @errors << OBJ_TYPE_ERRORS[:to_id]
      end
    else
      @errors << OBJ_TYPE_ERRORS[:to_type]
    end
  end

  def valid_type(type:)
    type.in? ::RecurringTransfer::VALID_RELATIONSHIP_CLASSES
  end

  def validate_amount
    if amount_in_cents.nil?
      @errors << { field: 'amount_in_cents', error: "can't be nil" }
    elsif amount_in_cents.zero?
      @errors << { field: 'amount_in_cents', error: "can't be zero" }
    elsif amount_in_cents < 0
      @errors <<
        { field: 'amount_in_cents', error: 'must be a positive integer' }
    elsif !obj.book?
      if amount_in_cents > obj.daily_transfer_limit
        @errors <<
          {
            field: 'amount_in_cents',
            error:
              "This exceeds your daily transfer limit of $#{
                cents_to_dollars obj.daily_transfer_limit
              }."
          }
      end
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
    elsif freq == 'yearly'
      validate_range(field: :month_one, range_start: 1, range_end: 12)
    end
    self
  end

  def validate_range(field:, range_start:, range_end:)
    if obj.send(field).present?
      unless obj.send(field).between?(range_start, range_end)
        @errors <<
          {
            field: field.to_s,
            error: "must be between #{range_start} and #{range_end}"
          }
      end
    else
      @errors << { field: field.to_s, error: 'must be present' }
    end
  end

  def validate_process_at
    @obj.process_at > Time.now.utc
  end

  def validate_conflicts
    checker = Accounts::TransferConflictChecker.new(obj: obj)
    return true if checker.valid?
    first_conflict = checker.conflicts[0]
    @errors <<
      { field: 'amount_in_cents', error: checker.error_message_for_response }
  end
end

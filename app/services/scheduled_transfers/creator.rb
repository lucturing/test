module ScheduledTransfers
  class Creator
    attr_reader :data_obj, :user, :scheduled_transfer, :errors

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             to: :data_obj

    OBJ_TYPE_ERRORS = {
      from_id: { field: 'from_id', error: 'could not be found' },
      from_type: { field: 'from_type', error: 'is not valid for transfers' },
      to_id: { field: 'to_id', error: 'could not be found' },
      to_type: { field: 'to_type', error: 'is not valid for transfers' }
    }

    def initialize(data:, user:)
      @data_obj = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @errors = []
      build
      self
    end

    def build
      @scheduled_transfer = ScheduledTransfer.new(data_obj.to_h)
      @scheduled_transfer.frequency = scheduled_transfer.frequency&.downcase
    end

    def create
      validate_from
      validate_to
      validate_schedule
      validate_amount
      if errors.empty?
        scheduled_transfer.save

        if !scheduled_transfer.persisted?
          scheduled_transfer.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        end
      end
      scheduled_transfer
    end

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
      type.in? ::ScheduledTransfer::VALID_RELATIONSHIP_CLASSES
    end

    def obj_for_type(type:, id:)
      query =
        if type == 'Counterparty'
          user.counterparties
        elsif type == 'Account'
          user.accounts
        elsif type == 'Goal'
          user.goals
        else
          nil
        end
      query ? query.find_by(id: id) : nil
    end

    def validate_amount
      if amount_in_cents.nil?
        @errors << { field: 'amount_in_cents', error: "can't be nil" }
      elsif amount_in_cents.zero?
        @errors << { field: 'amount_in_cents', error: "can't be zero" }
      elsif amount_in_cents < 0
        @errors <<
          { field: 'amount_in_cents', error: 'must be a positive integer' }
      end
    end

    def validate_schedule
      freq = scheduled_transfer.frequency

      unless freq.present?
        @errors << { field: 'frequency', error: 'must be present' }
      end
      unless scheduled_transfer.day_one.present?
        @errors << { field: 'day_one', error: 'must be present' }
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
      if scheduled_transfer.send(field).present?
        unless scheduled_transfer.send(field).between?(range_start, range_end)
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
  end
end

module ScheduledTransfers
  class Creator
    attr_reader :data_obj, :user, :scheduled_transfer, :errors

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
      validate_schedule
      validate_amount
      if errors.empty?
        begin
          scheduled_transfer.save
        rescue ActiveRecord::NotNullViolation => e
          # do nothing
        end

        if !scheduled_transfer.persisted?
          scheduled_transfer.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        end
      end
      scheduled_transfer
    end

    def validate_amount
      if scheduled_transfer.amount_in_cents.nil?
        @errors << { field: :amount_in_cents, error: "can't be blank" }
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

      # always validate day one.
      validate_range(
        field: :day_one,
        range_start: 1,
        range_end: freq.in?(%w[weekly every_other_week]) ? 7 : 31
      )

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

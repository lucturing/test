module Transfers
  class Creator
    include ::TransferrableLookup
    include ::TransferrableValidations

    attr_reader :data, :user, :obj, :errors

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             :service,
             :process_at,
             to: :data

    alias transfer obj

    def initialize(data:, user:)
      @data = OpenStruct.new(data.merge(creator: user))
      @user = user
      @errors = []
      @obj =
        Transfer.new(
          data.to_h.merge(
            process_at: format_date(data[:process_at]), creator: user
          )
        )
      self
    end

    def format_date(date)
      d = DateTime.parse(date)
      Time.parse("#{d.strftime('%Y-%m-%d')} #{Treasury::Ach::TIME_WINDOW}") -
        Transfers::Processor::HOURS_BEFORE_TP_BATCH.hours
    rescue StandardError
      @errors <<
        { field: 'process_at', error: 'must be a valid ISO8601 format' }
    end

    def create
      validate_from
      validate_to
      validate_process_at
      validate_amount

      if errors.empty?
        obj.save if obj.valid?

        if !obj.persisted?
          if to_type == 'Goal' && user.partner
            ActivityEvent.create(
              event: Activity::Goals::RecurringTransferCreated::EVENT,
              user: user.partner,
              meta: { id: to_id, async: true }
            )
          end
          obj.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        end
      end
      obj
    end
  end
end

module RecurringTransfers
  class Creator
    include ::TransferrableLookup
    include ::TransferrableValidations

    attr_reader :data_obj, :user, :obj, :errors

    delegate :from_id,
             :from_type,
             :to_id,
             :to_type,
             :amount_in_cents,
             to: :data_obj

    alias recurring_transfer obj

    def initialize(data:, user:)
      @data_obj = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @errors = []
      build
      self
    end

    def build
      attrs = data_obj.to_h
      attrs[:starts_at] = DateTime.parse(attrs[:starts_at]) if attrs[:starts_at]
      @obj = RecurringTransfer.new(attrs)
      @obj.frequency = obj.frequency&.downcase
    end

    def create
      validate_from
      validate_to
      validate_schedule
      validate_amount

      if errors.empty?
        obj.save if obj.valid?

        if !obj.persisted?
          obj.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end

          if from_type == 'Goal' || to_type == 'Goal' && obj.creator.partner
            ActivityEvent.create(
              event: Activity::Goals::RecurringTransferCreated,
              user: obj.creator.partner,
              meta: { id: obj.id }
            )
          end
        end
      end
      obj
    end
  end
end

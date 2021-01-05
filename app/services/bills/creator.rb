module Bills
  class Creator
    include ::SchedulingValidations

    attr_reader :data, :user, :bill, :errors

    alias obj bill

    def initialize(data:, user:)
      @data = OpenStruct.new(data.merge(creator_id: user.id))
      @user = user
      @errors = []
      build
      self
    end

    def build
      attrs = data.to_h
      attrs[:starts_on] =
        attrs[:starts_on] ? Date.parse(attrs[:starts_on]) : Date.today
      @bill = Bill.new(attrs)
      @bill.frequency = bill.frequency&.downcase
    end

    def create
      validate_schedule
      validate_amount

      if errors.empty?
        return bill unless errors.empty?

        bill.save if bill.valid?

        if !bill.persisted?
          bill.errors.messages.map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        end
      end
      bill
    end

    def validate_amount
      if bill.amount_in_cents.nil?
        @errors << { field: 'amount_in_cents', error: 'Must be present' }
      elsif bill.amount_in_cents.zero?
        @errors << { field: 'amount_in_cents', error: 'Must not be zero' }
      elsif bill.amount_in_cents < 0
        @errors <<
          { field: 'amount_in_cents', error: 'Must be a positive integer' }
      end
    end
  end
end

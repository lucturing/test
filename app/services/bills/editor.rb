module Bills
  class Editor
    include ::SchedulingValidations

    attr_reader :bill, :data, :errors, :user

    alias obj bill

    def initialize(bill:, data:, user:)
      @bill = bill
      @data = OpenStruct.new(data)
      @user = user
      @errors = []
    end

    def should_validate_schedule
      data.day_one != nil || data.day_two != nil || data.month_one != nil ||
        data.month_two != nil
    end

    def process
      amount_changing =
        data.amount_in_cents != nil &&
          bill.amount_in_cents != data.amount_in_cents
      schedule_changing =
        should_validate_schedule &&
          (
            bill.day_one != data.day_one || bill.day_two != data.day_two ||
              bill.month_one != data.month_one ||
              bill.month_two != data.month_two
          )
      amount_basis_changing =
        data.amount_basis != nil && bill.amount_basis != data.amount_basis

      bill.amount_in_cents = data.amount_in_cents if data.amount_in_cents != nil
      bill.day_one = data.day_one if data.day_one != nil
      bill.day_two = data.day_two if data.day_two != nil
      bill.month_one = data.month_one if data.month_one != nil
      bill.month_two = data.month_two if data.month_two != nil
      bill.notes = data.notes if data.notes != nil
      bill.amount_basis = data.amount_basis if data.amount_basis != nil
      bill.name = data.name if data.name.present?

      if data.split_data && data.split_data.length > 0
        @bill.split_data = JSON.parse(data.split_data)
      end

      validate_schedule
      validate_amount

      return bill.reload unless errors.empty?

      if bill.save
        if amount_changing || schedule_changing || amount_basis_changing
          bill.reissue_upcoming_payments(user: user)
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

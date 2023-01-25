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
      from =
        if data.from_id.present? && data.from_type.present?
          case data.from_type
          when 'Account'
            user.accounts.find_by(id: data.from_id)
          when 'Goal'
            user.goals.find_by(id: data.from_id)
          end
        end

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
      autopay_changing = data.autopay != nil && bill.autopay != data.autopay

      bill.assign_attributes(
        {
          amount_in_cents: data.amount_in_cents.presence,
          day_one: data.day_one.presence,
          day_two: data.day_two.presence,
          month_one: data.month_one.presence,
          month_two: data.month_two.presence,
          notes: data.notes.presence,
          emoji: data.emoji.presence,
          amount_basis: data.amount_basis.presence,
          name: data.name&.squish.presence,
          autopay: data.autopay,
          from: bill.account, # default value to pass autopay validations
          reserve_mode: data.reserve_mode,
          autopay_enabled_at: data.autopay ? Time.current : nil,
          counterparty: Counterparty.find_by(id: data.counterparty_id),
          starts_on: schedule_changing ? Date.current : nil,
          split_data:
            data.split_data.present? ? JSON.parse(data.split_data) : nil
        }.compact
      )

      validate_schedule
      validate_amount

      return bill.reload unless errors.empty?

      if bill.save
        # Reload to ensure BillReserve is loaded
        if bill.reload.manual_reserve?
          bill.update(from: bill.bill_reserve)
        else
          bill.update(from: bill.account)
        end

        if autopay_changing || amount_changing || amount_basis_changing
          bill.reissue_upcoming_payments(user: user)
        elsif schedule_changing
          bill.reissue_upcoming_payments(user: user)
        end
      else
        bill.errors.map do |e|
          @errors << { field: e.attribute, error: e.message }
        end
      end

      bill
    end

    def validate_amount
      if bill.amount_in_cents.nil?
        @errors << { field: 'amount_in_cents', error: 'Must be present' }
      elsif bill.amount_in_cents < 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a positive integer'
        }
      end
    end
  end
end

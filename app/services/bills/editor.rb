module Bills
  class Editor
    include ::SchedulingValidations

    attr_reader :bill, :data, :errors, :user, :starting_from

    alias obj bill

    def initialize(bill:, data:, user:)
      @bill = bill
      @data = OpenStruct.new(data)
      @user = user
      @starting_from = @data.starts_on || bill.starts_on
      @errors = []
    end

    def should_validate_schedule
      !data.day_one.nil? || !data.day_two.nil? || !data.month_one.nil? ||
        !data.month_two.nil?
    end

    def process
      amount_changing =
        !data.amount_in_cents.nil? &&
        bill.amount_in_cents != data.amount_in_cents
      schedule_changing =
        should_validate_schedule &&
        (
          bill.day_one != data.day_one || bill.day_two != data.day_two ||
            bill.month_one != data.month_one ||
            bill.month_two != data.month_two
        )
      amount_basis_changing =
        !data.amount_basis.nil? && bill.amount_basis != data.amount_basis
      autopay_changing = !data.autopay.nil? && bill.autopay != data.autopay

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
          starts_on: schedule_changing ? starting_from : nil,
          split_data: data.split_data.present? ? JSON.parse(data.split_data) : nil
        }.compact
      )

      if data.bureau_vendor_id
        bill.bureau_vendor_id = data.bureau_vendor_id
      elsif data.clear_bureau_vendor_id
        bill.bureau_vendor_id = nil
      end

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

        if amount_changing &&
           !(autopay_changing || amount_basis_changing || schedule_changing)
          results =
            bill.update_amount_for_upcoming_payments(
              amount_in_cents: bill.amount_in_cents,
              user:,
              starting_from:
            )
          if results.any? { |r| !r }
            @errors << {
              field: 'amount_in_cents',
              error: 'Unable to update all upcoming bills with new amount.'
            }
            ErrorLog.create(
              source: bill,
              data: {
                params: data,
                user_id: user.id,
                bill_payment_ids: bill.bill_payments.pluck(:id)
              },
              location: "#{self.class.name}#process",
              message: 'Bill Payment amount update failure'
            )
          end
        end

        if autopay_changing || amount_basis_changing || schedule_changing
          bill.reissue_upcoming_payments(
            user:,
            starting_from:
          )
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

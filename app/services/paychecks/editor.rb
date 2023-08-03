module Paychecks
  class Editor
    attr_reader :data, :paycheck, :errors

    def initialize(paycheck:, data:)
      @paycheck = paycheck
      @data = OpenStruct.new(data)
      @errors = []
    end

    def process
      paycheck.starts_on = data.starts_on if data.starts_on
      paycheck.name = data.name if data.name
      paycheck.frequency = data.frequency if data.frequency
      paycheck.day_one = data.day_one if data.day_one
      if data.day_two
        paycheck.day_two = data.day_two
      elsif data.day_two.nil? && paycheck.frequency != 'semi_monthly'
        paycheck.day_two = data.day_two
      end
      if data.amount_in_cents && data.amount_in_cents <= 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a dollar amount greater than $0.'
        }
      end
      paycheck.amount_in_cents = data.amount_in_cents if data.amount_in_cents

      paycheck.owner_id = data.owner_id if data.owner_id &&
        paycheck.account.user_ids.include?(data.owner_id.to_i)

      validate_schedule_limits if paycheck.paycheck_rules
      return false unless errors.empty?

      paycheck.save

      if data.active
        unless paycheck.activated_at?
          paycheck.update(activated_at: Time.current)
        end
      elsif data.active == false
        paycheck.update(activated_at: nil)
        SystemLog.create(source: paycheck, event: 'paycheck_deactivated')
      end
      paycheck
    end

    def validate_schedule_limits
      date = paycheck.schedule_calc.next_date
      checker =
        LimitChecker.new(
          disbursements:
            PaydayInstance
              .pending
              .where(
                process_on: date,
                paycheck: paycheck.account.paychecks.active
              )
              .flat_map(&:processable_disbursements),
          date: paycheck.schedule_calc.next_date,
          account: paycheck.account
        )
      if checker.errors.present?
        checker.errors.map do |e|
          @errors << { field: 'amount_in_cents', error: e[:amount_in_cents] }
        end
      end
    end
  end
end

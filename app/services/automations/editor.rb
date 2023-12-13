module Automations
  class Editor
    attr_reader :data, :automation, :errors

    def initialize(automation:, data:)
      @automation = automation
      @data = OpenStruct.new(data)
      @errors = []
    end

    def process
      automation.starts_on = data.starts_on if data.starts_on
      automation.name = data.name if data.name
      automation.frequency = data.frequency if data.frequency
      automation.day_one = data.day_one if data.day_one
      if data.day_two
        automation.day_two = data.day_two
      elsif data.day_two.nil? && automation.frequency != 'semi_monthly'
        automation.day_two = data.day_two
      end
      if data.amount_in_cents && data.amount_in_cents <= 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Must be a dollar amount greater than $0.'
        }
      end
      automation.amount_in_cents = data.amount_in_cents if data.amount_in_cents
      automation.disbursement_strategy = data.disbursement_strategy if data
        .disbursement_strategy

      automation.owner_id = data.owner_id if data.owner_id &&
        automation.account.user_ids.include?(data.owner_id.to_i)

      validate_schedule_limits if automation.automation_rules
      return false unless errors.empty?

      automation.save

      if data.active
        unless automation.activated_at?
          automation.update(activated_at: Time.current)
        end
      elsif data.active == false
        automation.update(activated_at: nil)
        SystemLog.create(source: automation, event: 'automation_deactivated')
      end
      automation
    end

    def validate_schedule_limits
      date = automation.schedule_calc.next_date
      checker =
        LimitChecker.new(
          disbursements:
            AutomationInstance
              .pending
              .where(
                process_on: date,
                automation: automation.account.automations.active
              )
              .flat_map(&:processable_disbursements),
          date: automation.schedule_calc.next_date,
          account: automation.account
        )
      if checker.errors.present?
        checker.errors.map do |e|
          @errors << { field: 'amount_in_cents', error: e[:amount_in_cents] }
        end
      end
    end
  end
end

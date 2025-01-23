module Automations
  class Editor
    attr_reader :data, :automation, :errors, :initial_state

    def initialize(automation:, data:)
      @automation = automation
      @data = OpenStruct.new(data)
      @errors = []
      @initial_state = automation.attributes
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

      unless data.fallback_to_ats.nil?
        automation.fallback_to_ats = data.fallback_to_ats
      end

      automation.owner_id = data.owner_id if data.owner_id &&
                                             automation.account.user_ids.include?(data.owner_id.to_i)

      validate_schedule_limits if automation.automation_rules
      return false unless errors.empty?

      if automation.source.is_a?(RecurringTransfer)
        if schedule_will_change?
          # create new recurring transfer
          replacer =
            RecurringTransfers::Replacer.new(
              recurring_transfer: automation.source,
              data: {
                amount_in_cents: automation.amount_in_cents,
                frequency: automation.frequency,
                day_one: automation.day_one,
                day_two: automation.day_two,
                from_id: automation.source.from_id,
                from_type: automation.source.from_type,
                to_id: automation.source.to_id,
                to_type: automation.source.to_type,
                starts_at: automation.source.starts_at.iso8601,
                creator_id: automation.creator_id
              },
              editor: automation.creator,
              no_notify: true
            )
          replacer.process
          new_source = replacer.replacement_recurring_xfer

          if new_source&.persisted? && replacer.errors.empty?
            old_source = automation.source
            automation.update(source: new_source)
            RecurringTransfers::Destroyer.new(
              recurring_transfer: old_source.reload,
              user: automation.creator
            ).process
          else
            @errors += replacer.errors
            return false
          end
        end

        if !schedule_will_change? &&
           automation.will_save_change_to_amount_in_cents?
          automation.source.update(amount_in_cents: automation.amount_in_cents)
          # TODO: Update existing unprocessed xfers
        end
      end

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
    ensure
      record_system_log
    end

    def schedule_will_change?
      automation.will_save_change_to_day_one? ||
        automation.will_save_change_to_day_two? ||
        automation.will_save_change_to_frequency?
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
      return unless checker.errors.present?

      checker.errors.map do |e|
        @errors << { field: 'amount_in_cents', error: e[:amount_in_cents] }
      end
    end

    def record_system_log
      SystemLog.create(
        event: 'automation.edit',
        message: 'Automation edit attempted.',
        source: automation,
        data: {
          update_params: data.to_h,
          previous_state: initial_state.to_h,
          errors:
        }
      )
    end
  end
end

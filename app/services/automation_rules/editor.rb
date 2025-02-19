module AutomationRules
  class Editor
    include AutomationValidations
    attr_reader :automation_rule,
                :disbursements,
                :editor,
                :errors,
                :child_automations_to_update,
                :initial_state

    delegate :automation, to: :automation_rule
    alias creator editor

    def initialize(automation_rule:, disbursements:, editor:)
      @editor = editor
      @automation_rule = automation_rule
      @disbursements = disbursements.map { |d| OpenStruct.new(d) }
      @errors = []
      @child_automations_to_update = []
      objectified_disbursements # hydrate state w/ lookups
      @initial_state = automation_rule.disbursements.map(&:to_creation_params)
    end

    def process
      return false if errors.any?

      validate_limits
      return false if errors.any?

      handle_removals
      handle_upserts

      automation_rule
        .errors
        .messages
        .map do |attr, value|
          @errors << { field: attr.to_s, error: value.join(', ') }
        end
    ensure
      record_system_log
    end

    def handle_upserts
      objectified_disbursements.map do |disb|
        existing =
          automation_rule.automation_disbursements.find_by(target: disb.to)
        if existing
          # Do not overwrite priority if supplied value is blank or zero. If
          # supplied & existing priority are both nil, zero will be used.
          priority =
            disb.priority&.zero? ? existing.priority.to_i : disb.priority.to_i
          existing.update(
            amount_in_cents: disb.amount_in_cents,
            priority:
          )
          Automation.where(source: existing)&.update(amount_in_cents: disb.amount_in_cents)
        else
          automation_rule
            .automation_disbursements
            .create(
              target: disb.to,
              amount_in_cents: disb.amount_in_cents,
              transfer_context:
                disb.transfer_context || Transfer::DEFAULT_CONTEXT,
              zeta_payee_id: disb.zeta_payee_id,
              priority: disb.priority.to_i
            )
            .tap do |new_disbursement|
              child =
                child_automations_to_update.find { |a| a.account == disb.to }
              child&.update(source: new_disbursement)
            end
        end
      end
    end

    def child_automations
      @child_automations ||=
        ::Automation.not_deleted.active.where(
          source: automation_rule.automation_disbursements
        )
    end

    def handle_removals
      automation_rule.automation_disbursements.map do |disb|
        existing =
          objectified_disbursements.find do |d|
            d.to.class.name == disb.target.class.name &&
              d.to.id == disb.target.id
          end

        next if existing

        if child_automations.any? { |a| a.account == disb.target }
          child_automations_to_update << disb
        end
        disb.destroy
      end
    end

    def record_system_log
      SystemLog.create(
        event: 'automation_rule.edit',
        message: 'Automation rule edit attempted.',
        source: automation_rule,
        data: {
          child_automation_ids: child_automations.map(&:id),
          new_disbursements: disbursements.map(&:to_h),
          old_disbursements: initial_state,
          errors:
        }
      )
    end
  end
end

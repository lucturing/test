module AutomationRules
  class Editor
    include AutomationValidations
    attr_reader :automation_rule, :disbursements, :editor, :errors

    delegate :automation, to: :automation_rule
    alias creator editor

    def initialize(automation_rule:, disbursements:, editor:)
      @editor = editor
      @automation_rule = automation_rule
      @disbursements = disbursements.map { |d| OpenStruct.new(d) }
      @errors = []
      objectified_disbursements # hydrate state w/ lookups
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
            priority: priority
          )
        else
          automation_rule.automation_disbursements.create(
            target: disb.to,
            amount_in_cents: disb.amount_in_cents,
            transfer_context:
              disb.transfer_context || Transfer::DEFAULT_CONTEXT,
            zeta_payee_id: disb.zeta_payee_id,
            priority: disb.priority.to_i
          )
        end
      end
    end

    def handle_removals
      automation_rule.automation_disbursements.map do |disb|
        existing =
          disbursements.find do |d|
            d.to_type == disb.target.class.name && d.to_id == disb.target.id
          end

        disb.destroy unless existing
      end
    end
  end
end

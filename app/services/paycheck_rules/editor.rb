module PaycheckRules
  class Editor
    include AutomationValidations
    attr_reader :paycheck_rule, :disbursements, :editor, :errors

    delegate :paycheck, to: :paycheck_rule
    alias creator editor

    def initialize(paycheck_rule:, disbursements:, editor:)
      @editor = editor
      @paycheck_rule = paycheck_rule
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

      paycheck_rule
        .errors
        .messages
        .map do |attr, value|
          @errors << { field: attr.to_s, error: value.join(', ') }
        end
    end

    def handle_upserts
      objectified_disbursements.map do |disb|
        existing =
          paycheck_rule.automation_disbursements.find_by(target: disb.to)
        if existing
          existing.update(amount_in_cents: disb.amount_in_cents)
        else
          paycheck_rule.automation_disbursements.create(
            target: disb.to,
            amount_in_cents: disb.amount_in_cents
          )
        end
      end
    end

    def handle_removals
      paycheck_rule.automation_disbursements.map do |disb|
        existing =
          disbursements.find do |d|
            d.to_type == disb.target.class.name && d.to_id == disb.target.id
          end

        disb.destroy unless existing
      end
    end
  end
end

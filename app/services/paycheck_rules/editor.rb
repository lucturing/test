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
    end

    def process
      validate_disbursements
      return false if errors.any?
      validate_limits
      return false if errors.any?
      previous_disbursements = paycheck_rule.disbursements
      if paycheck_rule.update(disbursements: disbursements.map(&:to_h))
        # SystemLog.create(
        #   source: paycheck_rule,
        #   event: 'paycheck_rule_updated',
        #   data: {
        #     previous_disbursements: previous_disbursements,
        #     new_disbursements: disbursements
        #   }
        # )
      else
        paycheck_rule
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end
    end
  end
end

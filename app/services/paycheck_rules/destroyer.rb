module PaycheckRules
  class Destroyer
    attr_reader :paycheck_rule, :editor, :errors

    def initialize(paycheck_rule:, editor: nil)
      @editor = editor
      @paycheck_rule = paycheck_rule
      @errors = []
    end

    def process
      paycheck_rule.update(deleted_at: Time.current, deleter: editor)
      paycheck_rule
        .payday_instances
        .upcoming
        .find_each { |payday| payday.update(status: PaydayInstance::CANCELED) }
    end
  end
end

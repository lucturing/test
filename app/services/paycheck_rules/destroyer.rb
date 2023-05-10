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
    end
  end
end

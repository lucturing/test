module Paychecks
  class Destroyer
    attr_reader :paycheck, :editor, :errors

    def initialize(paycheck:, editor: nil)
      @editor = editor
      @paycheck = paycheck
      @errors = []
    end

    def process
      return true if paycheck.deleted?
      archive_rules
      archive_paycheck
      paycheck.recurring_item_stream&.unarchive!
      paycheck.recurring_item_stream&.unpromote!
      paycheck.payday_instances.upcoming.map(&:run_predictions)
      paycheck.deleted?
    end

    def archive_rules
      paycheck
        .paycheck_rules
        .active
        .map do |rule|
          PaycheckRules::Destroyer.new(paycheck_rule: rule, editor: editor)
            .process
        end
    end

    def archive_paycheck
      paycheck.update(deleted_at: Time.current, deleter: editor)
    end
  end
end

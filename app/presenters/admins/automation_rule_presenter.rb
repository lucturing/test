module Admins
  class AutomationRulePresenter
    attr_reader :automation_rule

    def initialize(automation_rule:)
      @automation_rule = automation_rule
    end

    def method_missing(meth, *args)
      automation_rule.send(meth, *args)
    end

    def disbursements
      automation_rule.automation_disbursements.map do |disbursement|
        AutomationDisbursementPresenter.new(automation_instance: disbursement)
      end
    end
  end
end

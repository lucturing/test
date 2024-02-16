module Admins
  class AutomationPresenter
    attr_reader :automation

    def initialize(automation_id:)
      @automation =
        Automation
          .where(id: automation_id)
          .joins(
            :creator,
            :automation_rules,
            automation_instances: [
              :automation_disbursements,
              tran: :applied_rules
            ],
            automation_disbursements: %i[target transfer zeta_payee]
          )
          .first
    end

    def method_missing(meth, *args)
      automation.send(meth, *args)
    end

    def automation_instances
      automation_instances.map do |instance|
        AutomationInstancePresenter.new(automation_instance: instance)
      end
    end

    def automation_rules
      automation.automation_rules.map do |rule|
        AutomationRulePresenter.new(automation_rule: rule)
      end
    end
  end
end

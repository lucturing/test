module Admins
  class AutomationRulePresenter
    attr_reader :automation_rule

    def initialize(automation_rule:)
      @automation_rule = automation_rule
      singleton =
        class << self
          self
        end
      automation_rule.attributes.each do |key, value|
        singleton.send(:define_method, key) { automation_rule.send(key) }
      end
    end

    def [](key)
      automation_rule.send(key)
    end

    def disbursements
      automation_rule.automation_disbursements.map do |disbursement|
        AutomationDisbursementPresenter.new(
          automation_disbursement: disbursement
        )
      end
    end
  end
end

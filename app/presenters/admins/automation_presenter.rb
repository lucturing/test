module Admins
  class AutomationPresenter
    attr_reader :automation

    delegate :derived_schedule_dates,
             :active?,
             :owner,
             :creator,
             :schedule_editable?,
             :next_predicted_date,
             to: :automation

    def initialize(automation:)
      @automation = automation
      singleton =
        class << self
          self
        end
      automation.attributes.each do |key, value|
        singleton.send(:define_method, key) { automation.send(key) }
      end
    end

    def [](key)
      automation.send(key)
    end

    def automation_instances
      automation
        .automation_instances
        .order(process_on: :desc)
        .first(5)
        .map do |instance|
          AutomationInstancePresenter.new(automation_instance: instance)
        end
    end

    def automation_rules
      automation
        .automation_rules
        .order(process_on: :desc)
        .first(5)
        .map { |rule| AutomationRulePresenter.new(automation_rule: rule) }
    end
  end
end

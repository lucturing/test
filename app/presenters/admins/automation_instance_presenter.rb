module Admins
  class AutomationInstancePresenter
    attr_reader :automation_instance

    delegate :manually_processed?, to: :automation_instance

    def initialize(automation_instance:)
      @automation_instance = automation_instance
      singleton =
        class << self
          self
        end
      automation_instance.attributes.each do |key, _value|
        singleton.send(:define_method, key) { automation_instance.send(key) }
      end
    end

    def [](key)
      automation_instance.send(key)
    end

    def id
      automation_instance.id
    end

    def amount_in_cents
      automation_instance.amount_in_cents
    end

    def existing_or_expected_disbursements
      automation_instance.existing_or_expected_disbursements
    end

    def disbursements
      automation_instance
        .automation_disbursements
        .compact
        .map do |disbursement|
          AutomationDisbursementPresenter.new(
            automation_disbursement: disbursement
          )
        end
    end

    def automation
      automation_instance.automation
    end

    def automation_rule
      automation_instance.automation_rule
    end

    def automation_name
      automation_instance.automation.name
    end

    def results
      automation_instance
        .automation_disbursements
        .compact
        .map do |result|
          AutomationDisbursementPresenter.new(automation_disbursement: result)
        end
    end

    def tran
      automation_instance.tran
    end
  end
end

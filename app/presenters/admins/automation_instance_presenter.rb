module Admins
  class AutomationInstancePresenter
    attr_reader :automation_instance

    def initialize(automation_instance:)
      @automation_instance = automation_instance
    end

    def method_missing(meth, *args)
      automation_instance.send(meth, *args)
    end

    def id
      automation_instance.id
    end

    def amount_in_cents
      automation_instance.amount_in_cents
    end

    def disbursements
      automation_disbursements.map do |disbursement|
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
      automation_instance.results.map do |result|
        AutomationDisbursementPresenter.new(automation_disbursement: result)
      end
    end

    def tran
      automation_instance.tran
    end
  end
end

module Admins
  class AutomationDisbursementPresenter
    attr_reader :automation_disbursement

    def initialize(automation_disbursement:)
      @automation_disbursement = automation_disbursement
      singleton =
        class << self
          self
        end
      automation_disbursement.attributes.each do |key, _value|
        singleton.send(:define_method, key) do
          automation_disbursement.send(key)
        end
      end
    end

    def [](key)
      automation_disbursement.send(key)
    end

    def name(user: nil)
      automation_disbursement.name(user:)
    end

    def id
      automation_disbursement.id
    end

    def target
      automation_disbursement.target
    end

    def lunchlady_estimated_amount_in_cents
      automation_disbursement.lunchlady_estimated_amount_in_cents
    end

    def expected_or_processed_amount_in_cents
      automation_disbursement.expected_or_processed_amount_in_cents
    end

    def amount_in_cents
      automation_disbursement.amount_in_cents
    end

    def lunchlady_amount_in_cents
      automation_disbursement.lunchlady_estimated_amount_in_cents
    end

    def priority
      automation_disbursement.priority
    end

    def target_type
      automation_disbursement.target_type
    end

    def target_id
      automation_disbursement.target_id
    end

    def transfer_id
      automation_disbursement.transfer_id
    end

    def transfer
      automation_disbursement.transfer
    end

    def error_message
      automation_disbursement.error_message
    end

    def transfer_context
      automation_disbursement.transfer_context
    end

    def zeta_payee_id
      automation_disbursement.zeta_payee_id
    end

    def realized_amount_in_cents
      automation_disbursement.realized_amount_in_cents
    end

    def fulfillment_status
      automation_disbursement.fulfillment_status
    end

    def zeta_payee
      automation_disbursement.zeta_payee
    end
  end
end

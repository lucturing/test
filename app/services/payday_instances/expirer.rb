module PaydayInstances
  class Expirer
    attr_reader :payday_instance

    def initialize(payday_instance:)
      @payday_instance = payday_instance
    end

    def process
      unless payday_instance.pending? && payday_instance.processed_at.nil?
        return false
      end
      payday_instance.update(status: PaydayInstance::EXPIRED)
      payday_instance.paycheck_rule.create_payday_instances
    end
  end
end

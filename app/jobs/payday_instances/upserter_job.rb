module PaydayInstances
  class UpserterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        instance = PaydayInstance.find_by(id: id)
        return unless instance
        instance.paycheck_rule.create_payday_instances
      else
        PaydayInstance
          .where(process_on: Date.today, status: PaydayInstance::CANCELED)
          .pluck(:id)
          .map { |id| UpserterJob.perform_later(id: id) }
      end
    end
  end
end

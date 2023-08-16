module AutomationInstances
  class UpserterJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        instance = AutomationInstance.find_by(id: id)
        return unless instance
        instance.automation_rule.create_automation_instances
      else
        AutomationInstance
          .where(process_on: Date.today, status: AutomationInstance::CANCELED)
          .pluck(:id)
          .map { |id| UpserterJob.perform_later(id: id) }
      end
    end
  end
end

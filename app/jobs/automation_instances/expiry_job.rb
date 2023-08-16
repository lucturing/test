module AutomationInstances
  class ExpiryJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        automation_instance = AutomationInstance.find_by(id: id)
        AutomationInstances::Expirer.new(
          automation_instance: automation_instance
        ).process
      else
        AutomationInstance
          .unprocessed
          .where(
            'process_on < ?',
            AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days.ago
              .to_date
          )
          .pluck(:id)
          .map { |id| ExpiryJob.perform_later(id: id) }
      end
    end
  end
end

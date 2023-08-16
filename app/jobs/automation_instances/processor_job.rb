module AutomationInstances
  class ProcessorJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      AutomationInstance.find_by(id: id).process(async: false)
    end
  end
end

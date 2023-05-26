module PaydayInstances
  class ExpiryJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        payday_instance = PaydayInstance.find_by(id: id)
        PaydayInstances::Expirer.new(payday_instance: payday_instance).process
      else
        PaydayInstance
          .unprocessed
          .where(
            'process_on < ?',
            PaydayInstances::ProcessingQualifier::BUFFER_DAYS.days.ago.to_date
          )
          .pluck(:id)
          .map { |id| ExpiryJob.perform_later(id: id) }
      end
    end
  end
end

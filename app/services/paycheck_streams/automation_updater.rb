module PaycheckStreams
  class AutomationUpdater
    attr_reader :paycheck_stream, :incoming_ach_datum, :errors

    def initialize(paycheck_stream:, incoming_ach_datum: nil)
      @paycheck_stream = paycheck_stream
      @incoming_ach_datum = incoming_ach_datum || paycheck_stream.latest_incoming_ach_datum
      @errors = []
    end

    def process
      validate
      return false if errors.present?

      paycheck_stream.automations.active.not_deleted.each do |automation|
        if automation.amount_in_cents != incoming_ach_datum.amount_in_cents
          automation.update(
            amount_in_cents: incoming_ach_datum.amount_in_cents
          )
        end
        next if automation
                .reload
                .automation_instances
                .pending
                .unprocessed
                .exists?(
                  process_on: incoming_ach_datum.effective_date
                )

        next_instance = automation
                        .automation_instances
                        .pending
                        .unprocessed
                        .order(:process_on)
                        .first
        next_instance.update(process_on: incoming_ach_datum.effective_date)
        next_instance.run_predictions
        ::AutomationPlus::AutomationReminderJob.perform_later(
          automation_instance_id: next_instance.id
        )
      end
    end

    def validate
      unless paycheck_stream.automations.exists?
        @errors << { paycheck_stream: 'PaycheckStream is not automated' }
        return false
      end
      unless incoming_ach_datum.present?
        @errors << { paycheck_stream: 'IncomingAchDatum not found' }
        return false
      end
      true
    end
  end
end

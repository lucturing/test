module AutomationInstances
  class ProcessingQualifier
    BUFFER_DAYS = 5
    attr_reader :tx, :errors

    def initialize(tx:)
      @tx = tx
      @errors = []
    end

    def processable_range
      (tx.occurred_at.to_date - BUFFER_DAYS)..(
        tx.occurred_at.to_date + BUFFER_DAYS
      )
    end

    def matching_instances
      return @matching_instances if @matching_instances
      return [] unless matching_automations.any?

      @matching_instances, nsf_instances =
        AutomationInstance
          .unprocessed
          .where(
            process_on: processable_range,
            automation: matching_automations
          )
          .partition do |instance|
            tx.amount_in_cents >= instance.amount_in_cents
          end

      if nsf_instances.any?
        nsf_instances.each do |instance|
          instance.update(
            matched_nsf_tran_ids: instance.matched_nsf_tran_ids | [tx.id.to_s]
          )
        end
      end
      @matching_instances
    end

    private

    def matching_item_streams
      if tx.recurring_item_stream
        RecurringItemStream.where(id: tx.recurring_item_stream.id)
      else
        RecurringItemStream
          .where(source: tx.account)
          .where(
            'lower(merchant_name) = ? OR lower(merchant_name) = ?',
            tx.processed_name&.downcase,
            tx.name.downcase
          )
      end
    end

    def matching_automations
      @matching_automations ||=
        Automation.where(recurring_item_stream: matching_item_streams).active
    end
  end
end

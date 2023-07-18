module PaydayInstances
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
      unless tx.recurring_item_stream &&
               tx.recurring_item_stream&.paychecks&.active&.any?
        return []
      end

      @matching_instances, nsf_instances =
        PaydayInstance
          .unprocessed
          .where(
            process_on: processable_range,
            paycheck: tx.recurring_item_stream.paychecks.active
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
  end
end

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
      return [] if AutomationInstance.exists?(tran_id: tx.id)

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
          tx_ids = instance.matched_nsf_tran_ids | [tx.id.to_s]
          Tran
            .where.not(related_automation_instance_id: nil)
            .where(id: tx_ids)
            .update_all(related_automation_instance_id: instance.id)
          instance.update(matched_nsf_tran_ids: tx_ids)
        end
      end

      @matching_instances
    end

    private

    def matching_item_streams
      # If the tx has a recurring item stream, we can just use that.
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

    def matching_tran_automations
      # For automations that were created from a transaction, we need
      # to check for TXes that have the same name as the automation.
      @matching_tran_automations ||=
        ::RecurringDeposit
          .where(account: tx.account)
          .from_transaction
          .joins(:tran)
          .where(
            'lower(trans.name) = ? OR lower(trans.processed_name) = ?',
            tx.name.downcase,
            tx.processed_name&.downcase
          )
    end

    def matching_recurring_transfers
      # For automations that were created from a recurring transfer, we need
      # to check for TXes that have a transfer that belongs to the RT.
      @matching_recurring_transfers ||=
        if tx.transfer&.recurring_transfer
          ::RecurringDeposit
            .from_recurring_transfer
            .joins(recurring_transfer: :transfers)
            .where(recurring_transfer: { transfers: tx.transfer })
        else
          ::RecurringDeposit.none
        end
    end

    def matching_automations
      # For recurring deposit automation instances, we need to check for
      # transactions without a transfer that match up with the name
      # of the transaction that was used to create the automation.
      @matching_automations ||=
        Automation
          .where(recurring_item_stream: matching_item_streams)
          .or(Automation.where(id: matching_tran_automations.select(:id)))
          .or(Automation.where(id: matching_recurring_transfers.select(:id)))
          .active
          .not_deleted
    end
  end
end

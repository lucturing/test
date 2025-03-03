module AutomationInstances
  class ProcessingQualifier
    # If the transaction amount is less than 90% of the automation amount,
    # we don't want to process it.
    PROCESSING_AMOUNT_THRESHOLD = 0.9
    PAYCHECK_AMOUNT_THRESHOLD = 0.5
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
      if tx.transfer&.recurring_transfer_id.present? &&
         Automation.not_deleted.active.exists?(
           source: tx.transfer.recurring_transfer
         )
        return [tx.transfer.spawned_automation_instances.first].compact
      end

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
        threshold =
          if instance.automation.is_a?(Paycheck)
            PAYCHECK_AMOUNT_THRESHOLD
          else
            PROCESSING_AMOUNT_THRESHOLD
          end

        minimum_amount =
          case instance.automation.disbursement_strategy
          when Automation::LUNCH_LADY
            lunchlady_amount = ::AutomationInstances::DisbursementStrategies::Lunchlady
                               .new(
                                 automation_instance: instance,
                                 trigger_tx:
                                   OpenStruct.new(
                                     amount_in_cents: instance.automation.amount_in_cents
                                   )
                               )
                               .disbursement_amounts
                               .sum { |da|
              da[:recommended_amount]
            } * threshold
            # Do not set the minimum amount to more than the instance amount
            [
              lunchlady_amount,
              instance.amount_in_cents * threshold
            ].min
          else
            instance.amount_in_cents * threshold
          end

        tx.amount_in_cents >= minimum_amount
      end

      if nsf_instances.any?
        nsf_instances.each do |instance|
          tx_ids = instance.matched_nsf_tran_ids | [tx.id.to_s]
          Tran
            .where.not(related_automation_instance_id: nil)
            .where(id: tx_ids)
            .update_all(related_automation_instance_id: instance.id,
                        updated_at: Time.current)
          instance.update(matched_nsf_tran_ids: tx_ids)
        end
      end

      @matching_instances
    end

    private

    def matching_paycheck_streams
      if tx.incoming_ach_datum_id.present?
        ::Automation
          .active
          .not_deleted
          .where(source: tx.incoming_ach_datum.paycheck_stream)
      else
        Automation.none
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

    def matching_automation_disbursements
      # For automations that were created from an automation disbursement,
      # we need to check for TXes that have a transfer that belongs to the originating disbursement.
      @matching_automation_disbursements ||=
        if tx.transfer&.source_type == AutomationInstance.name
          # find automations created on this account that have a source of an AutomationDisbursement
          child_automations =
            ::RecurringDeposit
            .active
            .not_deleted
            .where(account: tx.account)
            .from_automation_disbursement

          # Next, find the automation that is the source of this TX
          parent_automation = tx.transfer.source.automation

          # Finally, find the automations that have a source of the parent automation
          child_automations.where(
            source_type: AutomationDisbursement.name,
            source_id:
              parent_automation.automation_rule_disbursements.pluck(:id)
          )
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
        .where(id: matching_tran_automations.select(:id))
        .or(Automation.where(id: matching_recurring_transfers.select(:id)))
        .or(
          Automation.where(id: matching_automation_disbursements.select(:id))
        )
        .or(Automation.where(id: matching_paycheck_streams.select(:id)))
        .active
        .not_deleted
        .where('automations.created_at < ?', tx.created_at) # We don't want to match automations that were created after the TX
    end
  end
end

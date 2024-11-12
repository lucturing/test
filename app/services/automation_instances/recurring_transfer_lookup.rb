module AutomationInstances
  class RecurringTransferLookup
    attr_reader :automation_instance

    delegate :automation, :process_on, to: :automation_instance
    delegate :source, to: :automation_disbursement_suggestions

    def initialize(automation_instance:)
      @automation_instance = automation_instance
    end

    def result
      possible_transfers.find do |transfer|
        transfer.spawned_automation_instances.pluck(:id) == automation_instance.id
      end
    end

    def possible_transfers
      unless source.is_a?(RecurringTransfer) && source.active?
        return Transfer.none
      end

      source.transfers
            .left_joins(:trans)
            .where(
              # do not return any transfer that has already had an automation
              # instance associated with its transactions
              'NOT EXISTS (SELECT 1 FROM automation_instances WHERE source_type = ? AND source_id = transfers.id)',
              Transfer.name
            )
            .order(Arel.sql(
                     ::Transfer.sanitize_sql_array(
                       # Order by date distance between the transfer's processed_at
                       # and the automation_instance's process_on
                       ['abs(? - transfers.processed_at) ASC, transfers.id ASC',
                        process_on]
                     )
                   ))
    end
  end
end

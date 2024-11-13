module AutomationInstances
  class RecurringTransferLookup
    attr_reader :automation_instance

    delegate :automation, :process_on, to: :automation_instance
    delegate :source, to: :automation

    def initialize(automation_instance:)
      @automation_instance = automation_instance
    end

    def result
      possible_transfers.first
    end

    def possible_transfers
      return Transfer.none unless source.is_a?(RecurringTransfer)
      return Transfer.none unless source.active?

      source
        .transfers
        .left_joins(:trans)
        .where(
          # do not return any transfer that has already had an automation
          # instance associated with its transactions
          <<~SQL,
            NOT EXISTS (
              SELECT 1 FROM trans
              WHERE related_automation_instance_id IS NOT NULL
              AND trans.transfer_id = transfers.id
            )
          SQL
          Transfer.name
        ).where(process_on: process_range)
        .order(
          Arel.sql(
            ::Transfer.sanitize_sql_array(
              # Order by date distance between the transfer's processed_at
              # and the automation_instance's process_on
              ['abs(transfers.process_on::DATE - ?) ASC, transfers.id ASC',
               process_on]
            )
          )
        )
    end

    def process_range
      (
        automation_instance.process_on - AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
      )..(
        automation_instance.process_on + AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
      )
    end
  end
end

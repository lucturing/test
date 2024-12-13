module Subaccounts
  class ContributionPresenter
    attr_reader :record

    def initialize(record)
      @record = record
    end

    def to_h
      present.to_h
    end

    def present
      OpenStruct.new(
        name:,
        date:,
        contribution_type:,
        id: record.id,
        amount_in_cents: record.amount_in_cents,
        owner: record.creator,
        frequency: record.frequency
      )
    end

    def contribution_type
      case record
      when Transfer
        'Transfer'
      when Automation, Paycheck, RecurringDeposit
        'Automation'
      when RecurringTransfer
        'RecurringTransfer'
      end
    end

    def date
      case record
      when Transfer
        record.process_on
      when Automation
        record.next_predicted_date
      when RecurringTransfer
        record.next_transfer&.process_on
      end
    end

    def name
      case record
      when Transfer
        'One-time'
      when Automation
        record.name
      when RecurringTransfer
        record.humanized_frequency
      end
    end
  end
end

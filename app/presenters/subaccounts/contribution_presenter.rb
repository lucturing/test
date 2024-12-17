module Subaccounts
  class ContributionPresenter
    attr_reader :record, :subaccount

    def initialize(record, subaccount = nil)
      @record = record
      @subaccount = subaccount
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
        amount_in_cents:,
        owner: record.creator,
        frequency: record.frequency,
        next_instance: OpenStruct.new(
          id: next_instance&.id,
          type: next_instance&.class&.name
        )
      )
    end

    def amount_in_cents
      case record
      when Automation
        record.next_amount_in_cents_for_target(subaccount)
      else
        record.amount_in_cents
      end
    end

    def contribution_type
      case record
      when Transfer
        'Transfer'
      when Automation
        # must specify this as Single Table Inheritance will
        # result in different names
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
        record.humanized_frequency.capitalize
      end
    end

    def next_instance
      case record
      when Automation
        record.next_unprocessed_instance
      when RecurringTransfer
        record.next_transfer
      when Transfer
        record
      end
    end
  end
end

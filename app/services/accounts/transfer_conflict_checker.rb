module Accounts
  class TransferConflictChecker
    include ApplicationHelper
    attr_reader :obj

    delegate :from_type, :from, :to_type, :to, :amount_in_cents, to: :obj

    def initialize(obj:)
      @obj = obj
      validate
    end

    def conflicts
      return @conflicts if @conflicts

      @conflicts =
        Accounts::TransferVelocityComparator.new(
          account: account,
          schedule: comparable_schedule,
          transfer_type: transfer_type
        ).conflicts
    end

    def valid?
      conflicts.empty?
    end

    def limit
      if obj.transfer_type == :credit
        Accounts::TransferVelocityComparator::CREDIT_LIMIT_IN_CENTS
      else
        Accounts::TransferVelocityComparator::DEBIT_LIMIT_IN_CENTS
      end
    end

    def error_message_for_response
      return nil if valid?
      "Because of your upcoming transfer on #{
        conflicts[0].strftime('%B %e')
      } it exceeds your daily transfer limit of $#{
        cents_to_dollars limit
      }. Either edit the amount or move it to another day."
    end

    def account
      @account ||=
        if from_type.in?(%w[Account Goal]) && to_type == 'Counterparty'
          from
        elsif to_type.in?(%w[Account Goal]) && from_type == 'Counterparty'
          to
        else
          nil
        end
    end

    def transfer_type
      if from_type.in?(%w[Account Goal])
        :debit
      elsif to_type.in?(%w[Account Goal])
        :credit
      else
        nil
      end
    end

    def comparable_schedule
      @comparable_schedule ||=
        schedule.map { |d| { Time.parse(d.to_s).to_s => amount_in_cents } }
    end

    private

    def validate
      unless account
        raise Exception.new(
                "#{obj.class} ##{obj.id} doesnt have an account as from or to"
              )
      end
    end

    def schedule
      @schedule ||=
        if obj.is_a?(RecurringTransfer)
          RecurringTransfers::Schedule.new(recurring_transfer: obj).list
        else
          [obj.process_at]
        end
    end
  end
end

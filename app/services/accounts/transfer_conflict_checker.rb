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
          transfer_type: transfer_type,
          obj_to_exclude: obj
        ).conflicts
    end

    def valid?
      conflicts.empty?
    end

    def error_message_for_response
      return nil if valid?
      "Because of your upcoming transfer on #{
        Time.parse(conflicts[0].to_s).strftime('%B %e')
      } it exceeds your daily transfer limit of $#{
        cents_to_dollars obj.daily_transfer_limit
      }. Either edit the amount or move it to another day."
    end

    def account
      @account ||=
        if from.is_a?(Subaccount)
          from.account
        elsif to.is_a?(Subaccount)
          to.account
        elsif from_type == 'Account' && to_type == 'Counterparty'
          from
        elsif to_type == 'Account' && from_type == 'Counterparty'
          to
        elsif from_type == 'Account' && to_type == 'Account'
          from
        else
          nil
        end
    end

    def transfer_type
      if from_type.in?(%w[Account Subaccount Goal])
        :debit
      elsif to_type.in?(%w[Account Goal Subaccount])
        :credit
      else
        nil
      end
    end

    def comparable_schedule
      @comparable_schedule ||=
        schedule.map { |d| { d.to_s => amount_in_cents } }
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
          [obj.process_on]
        end
    end
  end
end

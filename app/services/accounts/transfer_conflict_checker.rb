module Accounts
  class TransferConflictChecker
    include ApplicationHelper
    attr_reader :obj, :conflicts

    delegate :from_type,
             :from,
             :to_type,
             :to,
             :amount_in_cents,
             :limit_type,
             :account,
             :process_on,
             to: :obj

    def initialize(obj:)
      @obj = obj
      @conflicts = []
      validate
      check_for_conflicts
    end

    def velocities
      @velocities ||=
        TransferVelocityDeducer
          .new(account: account, obj_to_exclude: obj)
          .schedule(range_end: schedule.sort.last)
    end

    def check_for_conflicts
      if @obj.internal_book? || @obj.external_book? || @obj.bypass_ach_limit?
        return
      end
      period = 'day'
      lre =
        account.limit_restriction_for(period: period, limit_type: limit_type)
      if lre
        velocities[limit_type.to_sym].map do |d, amt|
          next unless d.to_s.in?(schedule.map(&:to_s))
          if amt + amount_in_cents.abs > lre.amount_in_cents
            msg =
              "Because of your upcoming transfer on #{
                Time.parse(d.to_s).strftime('%B %-d')
              } it exceeds your transfer limit. Either edit the amount or move it to another day."
            @conflicts << { d => msg }
          end
        end
      else
        msg =
          "Account has no limit restriction for #{period} period for #{limit_type}"
        ErrorLog.create(
          location: "#{self.class}#check_for_conflicts",
          message: msg,
          data: {
            account_id: account.id
          },
          source: account
        )
        @conflicts << {
          Date.current =>
            'Please contact your concierge about your recurring transfer limit'
        }
      end
    end

    def valid?
      conflicts.empty?
    end

    def validate
      unless account
        @obj.ensure_account_id_is_set
        unless account
          raise Exception.new(
                  "#{obj.class} ##{obj.id} doesnt have an account as from or to"
                )
        end
      end
    end

    def schedule
      @schedule ||=
        if obj.is_a?(RecurringTransfer)
          RecurringSchedule.new(obj: obj).list
        else
          [obj&.process_on].compact
        end
    end
  end
end

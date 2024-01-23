module Accounts
  class TransferVelocityDeducer
    attr_reader :account, :load_dates, :obj_to_exclude

    KEYS = %i[
      check_issue
      ach_credit
      ach_debit
      wire
      astra_ach_credit
      astra_ach_debit
    ]

    def initialize(account:, obj_to_exclude: nil)
      @account = account
      @obj_to_exclude = obj_to_exclude
      @load_dates =
        KEYS.inject({}) do |result, element|
          result[element] = {}
          result
        end
    end

    # Dont include instances of a recurring as that will be included in the recurring calculations.
    def transfers(type:)
      base =
        Transfer.where(
          account: account,
          limit_type: type.to_s,
          recurring_transfer_id: nil,
          bypass_ach_limit: false
        ).unprocessed
      if obj_to_exclude && obj_to_exclude.is_a?(Transfer)
        base.where.not(id: obj_to_exclude.id)
      else
        base
      end
    end

    def recurring_transfers(type:)
      base = RecurringTransfer.where(limit_type: type, account: account).active

      if obj_to_exclude && obj_to_exclude.is_a?(RecurringTransfer)
        base.where.not(id: obj_to_exclude.id)
      else
        base
      end
    end

    def schedule(range_end: 1.year.from_now)
      @schedule ||=
        KEYS.each_with_object(load_dates) do |segment, memo|
          transfers(type: segment).map do |xfer|
            date = xfer.process_on
            next unless date.present?
            memo[segment][date.to_s] ||= 0
            memo[segment][date.to_s] += xfer.amount_in_cents
          end
          recurring_transfers(type: segment).map do |r_xfer|
            RecurringSchedule
              .new(obj: r_xfer)
              .list(limit: range_end)
              .map do |date|
                utc_date = date.in_time_zone('UTC').to_date
                memo[segment][utc_date.to_s] ||= 0
                memo[segment][utc_date.to_s] += r_xfer.amount_in_cents
              end
          end
          memo[segment] = memo[segment].sort_by { |k, v| Time.parse(k) }.to_h
        end
    end
  end
end

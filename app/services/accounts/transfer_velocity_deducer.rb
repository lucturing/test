module Accounts
  class TransferVelocityDeducer
    attr_reader :account, :load_dates, :obj_to_exclude

    def initialize(account:, obj_to_exclude: nil)
      @account = account
      @obj_to_exclude = obj_to_exclude
      @load_dates = { ach_credit: {}, ach_debit: {}, wire: {} }
    end

    # Dont include instances of a recurring as that will be included in the recurring calculations.
    def transfers(type:)
      base =
        if type.to_s == 'ach_debit'
          # this is money moving INTO zeta
          Transfer.where(account: account, from_type: 'Counterparty')
        elsif type.to_s == 'ach_credit'
          # this is money moving OUT OF zeta
          Transfer.where(account: account, to_type: 'Counterparty')
        elsif type.to_s == 'wire'
          Transfer.where(account: account, provider: 'wire')
        else
          Transfer.none
        end.where(recurring_transfer_id: nil, bypass_ach_limit: false)
          .unprocessed
      if obj_to_exclude && obj_to_exclude.is_a?(Transfer)
        base.where.not(id: obj_to_exclude.id)
      else
        base
      end
    end

    def recurring_transfers(type:)
      base =
        if type.to_s == 'ach_debit'
          RecurringTransfer.where(from_type: 'Counterparty', account: account)
        elsif type.to_s == 'ach_credit'
          RecurringTransfer.where(to_type: 'Counterparty', account: account)
        else
          RecurringTransfer.none
        end.active

      if obj_to_exclude && obj_to_exclude.is_a?(RecurringTransfer)
        base.where.not(id: obj_to_exclude.id)
      else
        base
      end
    end

    def schedule(range_end: 1.year.from_now)
      %i[ach_credit ach_debit wire].map do |segment|
        transfers(type: segment).map do |xfer|
          next unless xfer.process_on
          record(
            date: xfer.process_on,
            amount_in_cents: xfer.amount_in_cents,
            segment: segment
          )
        end

        recurring_transfers(type: segment).map do |r_xfer|
          RecurringSchedule
            .new(obj: r_xfer)
            .list(limit: range_end)
            .map do |date|
              record(
                date: date.in_time_zone('UTC').beginning_of_day,
                amount_in_cents: r_xfer.amount_in_cents,
                segment: segment
              )
            end
        end
      end
      load_dates[:ach_credit] =
        load_dates[:ach_credit].sort_by { |k, v| Time.parse(k) }.to_h
      load_dates[:ach_debit] =
        load_dates[:ach_debit].sort_by { |k, v| Time.parse(k) }.to_h
      load_dates[:wire] =
        load_dates[:wire].sort_by { |k, v| Time.parse(k) }.to_h
      load_dates
    end

    private

    def record(date:, amount_in_cents:, segment:)
      if @load_dates[segment].has_key?(date.to_s)
        @load_dates[segment][date.to_s] += amount_in_cents
      else
        @load_dates[segment][date.to_s] = amount_in_cents
      end
    end
  end
end

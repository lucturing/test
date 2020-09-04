module Accounts
  class TransferVelocityDeducer
    attr_reader :account, :load_dates, :obj_to_exclude

    def initialize(account:, obj_to_exclude: nil)
      @account = account
      @obj_to_exclude = obj_to_exclude
      @load_dates = { credit: {}, debit: {} }
    end

    # Dont include instances of a recurring as that will be included in the recurring calculations.
    def transfers(type:)
      base =
        if type.to_s == 'debit'
          Transfer.where(from: account, to_type: 'Counterparty')
        elsif type.to_s == 'credit'
          Transfer.where(to: account, from_type: 'Counterparty')
        else
          Transfer.none
        end.where(recurring_transfer_id: nil).unprocessed
      if obj_to_exclude && obj_to_exclude.is_a?(Transfer)
        base.where.not(id: obj_to_exclude.id)
      else
        base
      end
    end

    def recurring_transfers(type:)
      base =
        if type.to_s == 'debit'
          RecurringTransfer.where(from: account, to_type: 'Counterparty')
        elsif type.to_s == 'credit'
          RecurringTransfer.where(to: account, from_type: 'Counterparty')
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
      %i[credit debit].map do |segment|
        transfers(type: segment).map do |xfer|
          next unless xfer.process_at
          record(
            date: xfer.process_at.beginning_of_day,
            amount_in_cents: xfer.amount_in_cents,
            segment: segment
          )
        end

        recurring_transfers(type: segment).map do |r_xfer|
          RecurringTransfers::Schedule.new(recurring_transfer: r_xfer).list(
            limit: range_end
          ).map do |date|
            record(
              date: date.in_time_zone('UTC').beginning_of_day,
              amount_in_cents: r_xfer.amount_in_cents,
              segment: segment
            )
          end
        end
      end
      load_dates[:credit] =
        load_dates[:credit].sort_by { |k, v| Time.parse(k) }.to_h
      load_dates[:debit] =
        load_dates[:debit].sort_by { |k, v| Time.parse(k) }.to_h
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

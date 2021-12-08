module Accounts
  class TransferVelocityDeducer
    attr_reader :account, :load_dates, :obj_to_exclude

    def initialize(account:, obj_to_exclude: nil)
      @account = account
      @obj_to_exclude = obj_to_exclude
      @load_dates = { check_issue: {}, ach_credit: {}, ach_debit: {}, wire: {} }
    end

    # Dont include instances of a recurring as that will be included in the recurring calculations.
    def transfers(type:)
      base =
        if type.to_s == 'ach_debit'
          # this is money moving INTO zeta
          Transfer.where(
            account: account,
            from_type: 'Counterparty',
            provider: 'ach'
          )
        elsif type.to_s == 'ach_credit'
          # this is money moving OUT OF zeta
          Transfer.where(
            account: account,
            to_type: 'Counterparty',
            provider: 'ach'
          )
        elsif type.to_s == 'wire'
          Transfer.where(account: account, provider: 'wire')
        elsif type.to_s == 'check_issue'
          Transfer.where(account: account, provider: 'check_issue')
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
      @schedule ||=
        %i[check_issue ach_credit ach_debit wire].each_with_object(
          load_dates
        ) do |segment, memo|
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

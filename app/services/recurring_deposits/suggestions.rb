module RecurringDeposits
  class Suggestions
    attr_reader :account
    def initialize(account:)
      @account = account
    end

    def list
      transactions
    end

    private

    def transactions
      recurring_transfer_items + non_odfi_recurring_items
    end

    def recurring_transfer_items
      account
        .recurring_transfers_to
        .joins(transfers: :trans)
        .active
        .distinct
        .map do |recurring_transfer|
          latest_tran =
            recurring_transfer.trans.where(account: account) # handle case where transfer is cross-team
              .order(:bank_timestamp).last

          Presenters::Suggestion.new(
            latest_tran: latest_tran,
            average_amount_in_cents: recurring_transfer.amount_in_cents,
            frequency: recurring_transfer.frequency,
            first_date:
              recurring_transfer.transfers.minimum(:transaction_appeared_at),
            next_predicted_date: recurring_transfer.schedule_calc.next_date,
            date_editable: false
          )
        end
    end

    def non_odfi_recurring_items
      base_trans
        .group_by(&:name)
        .map do |name, trans|
          filtered =
            trans.filter do |tran|
              # If the transaction is not push-to-card, then it is not eligible (Likely a refund)
              next true if tran.card_id.nil?
              tran.is_push_to_card?
            end

          # If there are less than 2 filtered transactions, then it is not eligible to be a suggestion
          next if filtered.length < 2

          deriver =
            RecurringDeposits::ScheduleDeriver.new(
              dates: filtered.map(&:bank_timestamp)
            )

          # Exclude daily suggestions as they're bad automation targets
          next if deriver.frequency == RecurringDeposits::ScheduleDeriver::DAILY

          # Exclude irregular suggestions if there are less than 3 transactions
          # to avoid false positives
          if deriver.frequency ==
               RecurringDeposits::ScheduleDeriver::IRREGULAR &&
               filtered.length < 3
            next
          end

          Presenters::Suggestion.new(
            latest_tran: filtered.sort_by(&:bank_timestamp).last,
            average_amount_in_cents:
              filtered.sum(&:amount_in_cents) / filtered.length,
            frequency: deriver.frequency,
            first_date: filtered.sort_by(&:bank_timestamp).first.bank_timestamp,
            next_predicted_date: deriver.schedule.date_after,
            date_editable: true,
            tx_count: filtered.length
          )
        end
        .compact
    end

    def base_trans
      account
        .trans
        .where(occurred_at: 3.months.ago..Date.current)
        .not_microdeposit
        .credit
        .where(
          recurring_transfer_frequency: nil,
          transfer_id: nil,
          check_deposit_id: nil,
          recurring_item_stream_id: nil
        )
    end
  end
end

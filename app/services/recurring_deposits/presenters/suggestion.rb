module RecurringDeposits
  module Presenters
    class Suggestion
      attr_reader :tran,
                  :recurring_transfer,
                  :average_amount_in_cents,
                  :frequency,
                  :first_date,
                  :next_predicted_date,
                  :date_editable,
                  :tx_count

      def initialize(
        latest_tran:,
        recurring_transfer: nil,
        average_amount_in_cents:,
        frequency:,
        first_date:,
        next_predicted_date:,
        date_editable:,
        tx_count: nil
      )
        @tran = latest_tran
        @recurring_transfer = recurring_transfer
        @average_amount_in_cents = average_amount_in_cents
        @frequency = frequency
        @first_date = first_date
        @next_predicted_date = next_predicted_date
        @date_editable = date_editable
        @tx_count = tx_count
      end

      def to_h
        {
          id: id,
          average_amount_in_cents: average_amount_in_cents,
          frequency: frequency,
          first_date: first_date,
          next_predicted_date: next_predicted_date,
          last_amount_in_cents: last_amount_in_cents,
          merchant_name: name,
          last_date: last_date,
          date_editable: date_editable,
          source_type: source_type,
          tx_count: tx_count,
          category: category
        }
      end

      def id
        recurring_transfer.present? ? recurring_transfer.id : tran&.id
      end

      def name
        recurring_transfer&.from&.name || tran&.name
      end
      alias_method :merchant_name, :name

      def last_amount_in_cents
        recurring_transfer&.amount_in_cents || tran&.amount_in_cents
      end

      def last_date
        tran&.occurred_at
      end

      def category
        return 'transfer' if recurring_transfer.present?
        tran&.category_name
      end

      def source_type
        recurring_transfer.present? ? RecurringTransfer.name : Tran.name
      end
    end
  end
end

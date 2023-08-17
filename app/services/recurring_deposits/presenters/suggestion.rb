module RecurringDeposits
  module Presenters
    class Suggestion
      attr_reader :tran,
                  :average_amount_in_cents,
                  :frequency,
                  :first_date,
                  :next_predicted_date,
                  :date_editable,
                  :tx_count
      delegate :id, to: :tran, allow_nil: true

      def initialize(
        latest_tran:,
        average_amount_in_cents:,
        frequency:,
        first_date:,
        next_predicted_date:,
        date_editable:,
        tx_count: nil
      )
        @tran = latest_tran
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
          name: name,
          last_date: last_date,
          date_editable: date_editable,
          tx_count: tx_count
        }
      end

      def last_amount_in_cents
        tran.amount_in_cents
      end

      def name
        tran.name
      end

      def last_date
        tran.bank_timestamp
      end
    end
  end
end

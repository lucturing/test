module RecurringDeposits
  module Presenters
    class Suggestion
      attr_reader :tran,
                  :source,
                  :average_amount_in_cents,
                  :frequency,
                  :first_date,
                  :next_predicted_date,
                  :date_editable,
                  :tx_count

      def initialize(
        latest_tran:,
        source: nil,
        average_amount_in_cents:,
        frequency:,
        first_date:,
        next_predicted_date:,
        date_editable:,
        tx_count: nil
      )
        @tran = latest_tran
        @source = source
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
        source.present? ? source.id : tran&.id
      end

      def name
        if automation_disbursement.present?
          return(
            "#{automation_disbursement.source.automation.creator.first_name.possessive} automation to Team #{automation_disbursement.target.team.name}"
          )
        end
        recurring_transfer&.from&.name || tran&.name
      end
      alias_method :merchant_name, :name

      def last_amount_in_cents
        source&.try(:amount_in_cents) || tran&.amount_in_cents
      end

      def last_date
        tran&.occurred_at
      end

      def category
        if recurring_transfer.present? || automation_disbursement.present?
          return 'transfer'
        end
        tran&.category_name
      end

      def source_type
        source.present? ? source.class.name : Tran.name
      end

      def recurring_transfer
        @recurring_transfer ||= source.is_a?(RecurringTransfer) ? source : nil
      end

      def automation_disbursement
        @automation_disbursement ||=
          source.is_a?(AutomationDisbursement) ? source : nil
      end
    end
  end
end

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
        average_amount_in_cents:,
        frequency:,
        first_date:,
        next_predicted_date:,
        date_editable:,
        source: nil,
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
          id:,
          average_amount_in_cents:,
          frequency:,
          first_date:,
          next_predicted_date:,
          last_amount_in_cents:,
          merchant_name: name,
          last_date:,
          date_editable:,
          source_type:,
          tx_count:,
          category:,
          flow:,
          owner:
        }
      end

      def id
        source.present? ? source.id : tran&.id
      end

      def flow
        if source.is_a?(Automation)
          return 'automation'
        elsif source.is_a?(PaycheckStream)
          return 'paycheck'
        end

        if source.is_a?(Automation) && source.source.is_a?(PaycheckStream)
          return 'paycheck'
        end

        'other_deposit'
      end

      def owner
        if source.is_a?(PaycheckStream)
          source.owner
        elsif source.is_a?(Automation)
          source.creator
        end
      end

      def name
        if source.is_a?(PaycheckStream)
          return source.suggested_automation_name
        elsif source.is_a?(Automation)
          return source.name
        elsif automation_disbursement.present?
          return(
            "#{automation_disbursement.source.automation.creator.first_name.possessive} automation to Team #{automation_disbursement.target.team.name}"
          )
        end

        recurring_transfer&.from&.name || tran&.name
      end
      alias merchant_name name

      def last_amount_in_cents
        return source.latest_amount_in_cents if source.is_a?(PaycheckStream)

        source&.try(:amount_in_cents) || tran&.amount_in_cents
      end

      def last_date
        source&.try(:last_occurrence_at) || tran&.occurred_at
      end

      def category
        if source.is_a?(PaycheckStream) || source.is_a?(Paycheck)
          return 'paycheck'
        elsif source.is_a?(Automation)
          return 'automation'
        elsif recurring_transfer.present? || automation_disbursement.present?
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

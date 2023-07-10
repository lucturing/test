module Paychecks
  module Suggestors
    class Bill
      attr_reader :bill, :pay_frequency, :excluded_paycheck_ids

      def initialize(bill:, pay_frequency:, excluded_paycheck_ids: [])
        @bill = bill
        @pay_frequency = pay_frequency
        @excluded_paycheck_ids = excluded_paycheck_ids
      end

      def suggestion
        OpenStruct.new(
          to: bill.bill_reserve,
          total_needed_in_cents: total_needed,
          amount_in_cents: amount_in_cents,
          other_contribution_amount_in_cents:
            other_contribution_amount_in_cents,
          total_other_contribution_over_time:
            total_other_contribution_over_time,
          paycheck_instance_count: paycheck_multiplier
        )
      end

      def bill_payments_per_paycheck
        multiplier_mapping.dig(bill.frequency.to_s, pay_frequency.to_s).ceil(3)
      end

      def paychecks_per_bill_payment
        multiplier_mapping.dig(pay_frequency.to_s, bill.frequency.to_s).floor(3)
      end

      def paycheck_multiplier
        multiplier_mapping.dig(pay_frequency.to_s, bill.frequency.to_s).ceil(3)
      end

      # this is the total sum of all the bill payments that occur within the
      # paycheck frequency
      def total_needed
        (bill.amount_in_cents * bill_payments_per_paycheck).ceil # always round up
      end

      # this is the recommended amount needed per paycheck to meet your bill
      def amount_in_cents
        amt = total_needed - other_contribution_amount_in_cents
        amt < 0 ? 0 : amt
      end

      def other_contribution_amount_in_cents
        if @other_contribution_amount_in_cents
          return @other_contribution_amount_in_cents
        end
        other_disbursements =
          AutomationDisbursement
            .where(target: bill.bill_reserve, source_type: PaycheckRule.name)
            .select do |ad|
              ad.source.paycheck.active? &&
                !ad.source.paycheck.id.in?(excluded_paycheck_ids)
            end
        return 0 unless other_disbursements.present?

        # take each disbursement, and get the multiplier for its frequency
        # converted to the pay frequency and multiply the disbursement
        # amount by the multiplier.
        @other_contribution_amount_in_cents =
          other_disbursements.reduce(0) do |sum, disb|
            if disb.source.paycheck.frequency == bill.frequency
              sum + disb.amount_in_cents
            else
              multiplier =
                multiplier_mapping
                  .dig(disb.source.paycheck.frequency, pay_frequency)
                  .ceil(3)
              sum + (disb.amount_in_cents * multiplier)
            end
          end
      end

      def total_other_contribution_over_time
        other_contribution_amount_in_cents
      end

      def multiplier_mapping
        @multiplier_mapping ||= PaydayFrequencyMapping.mapping
      end
    end
  end
end

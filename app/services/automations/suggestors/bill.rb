module Automations
  module Suggestors
    class Bill
      attr_reader :bill, :deposit_frequency, :excluded_automation_ids

      def initialize(bill:, deposit_frequency:, excluded_automation_ids: [])
        @bill = bill
        @deposit_frequency = deposit_frequency
        @excluded_automation_ids = excluded_automation_ids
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
          paycheck_instance_count: deposit_multiplier,
          automation_instance_count: deposit_multiplier
        )
      end

      def bill_payments_per_deposit
        multiplier_mapping
          .dig(bill.frequency.to_s, deposit_frequency.to_s)
          .ceil(3)
      end

      def deposits_per_bill_payment
        multiplier_mapping
          .dig(deposit_frequency.to_s, bill.frequency.to_s)
          .floor(3)
      end

      def deposit_multiplier
        multiplier_mapping
          .dig(deposit_frequency.to_s, bill.frequency.to_s)
          .ceil(3)
      end

      # this is the total sum of all the bill payments that occur within the
      # deposit frequency
      def total_needed
        (bill.amount_in_cents * bill_payments_per_deposit).ceil # always round up
      end

      # this is the recommended amount needed per deposit to meet your bill
      def amount_in_cents
        amt = total_needed - other_contribution_amount_in_cents
        amt < 0 ? 0 : amt
      end

      def other_disbursements
        @other_disbursements ||=
          AutomationDisbursement
            .where(target: bill.bill_reserve, source_type: AutomationRule.name)
            .select do |ad|
              ad.source.automation.active? &&
                !ad.source.automation.id.in?(excluded_automation_ids)
            end
      end

      def other_contribution_amount_in_cents
        if @other_contribution_amount_in_cents
          return @other_contribution_amount_in_cents
        end

        return 0 unless other_disbursements.present?

        # take each disbursement, and get the multiplier for its frequency
        # converted to the deposit frequency and multiply the disbursement
        # amount by the multiplier.
        @other_contribution_amount_in_cents =
          other_disbursements.reduce(0) do |sum, disb|
            multiplier =
              multiplier_mapping
                .dig(disb.source.automation.frequency, deposit_frequency)
                .ceil(3)
            sum + (disb.amount_in_cents * multiplier)
          end
      end

      def total_other_contribution_over_time
        other_contribution_amount_in_cents * deposits_per_bill_payment
      end

      def multiplier_mapping
        @multiplier_mapping ||= DepositFrequencyMapping.mapping
      end
    end
  end
end

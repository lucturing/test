module Paychecks
  module Suggestors
    class Goal
      attr_reader :goal, :pay_frequency, :excluded_paycheck_ids

      delegate :automation_eligible?, to: :goal

      def initialize(goal:, pay_frequency:, excluded_paycheck_ids: [])
        @goal = goal
        @pay_frequency = pay_frequency
        @excluded_paycheck_ids = excluded_paycheck_ids
      end

      def suggestion
        OpenStruct.new(
          to: goal,
          total_needed_in_cents: automation_eligible? ? total_needed : nil,
          amount_in_cents: automation_eligible? ? amount_in_cents : nil,
          other_contribution_amount_in_cents:
            other_contribution_amount_in_cents,
          total_other_contribution_over_time:
            if goal.target_date.present?
              total_other_contribution_over_time
            else
              nil
            end,
          paycheck_instance_count:
            goal.target_date.present? ? paychecks_per_goal : nil
        )
      end

      def paychecks_per_goal
        AutosaveCalculator.new(
          frequency: pay_frequency,
          target_date: goal.target_date,
          amount_in_cents: nil
        ).instance_count
      end

      # this is the total amount of money needed per paycheck for the # of goal payments
      def total_needed
        AutosaveCalculator.new(
          frequency: pay_frequency,
          target_date: goal.target_date,
          amount_in_cents: (goal.target_amount_in_cents - goal.balance_in_cents)
        ).amount_in_cents_per_instance
      end

      # this is the recommended amount needed per paycheck to meet your goal
      def amount_in_cents
        amt = total_needed - other_contribution_amount_in_cents
        amt < 0 ? 0 : amt
      end

      def other_disbursements
        @other_disbursements ||=
          AutomationDisbursement
            .where(target: goal, source_type: PaycheckRule.name)
            .select do |ad|
              ad.source.paycheck.active? &&
                !ad.source.paycheck.id.in?(excluded_paycheck_ids)
            end
      end

      def other_contribution_amount_in_cents
        return 0 unless other_disbursements.present?

        other_disbursements.reduce(0) do |sum, disb|
          denominator =
            denominator_mapping.dig(
              disb.source.paycheck.frequency.to_s,
              pay_frequency
            ) || 1
          sum + (disb.amount_in_cents.to_f / denominator).floor
        end
      end

      def total_other_contribution_over_time
        other_contribution_amount_in_cents * paychecks_per_goal
      end

      def denominator_mapping
        @denominator_mapping ||= PaydayFrequencyMapping.mapping
      end
    end
  end
end

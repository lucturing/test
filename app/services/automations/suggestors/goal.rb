module Automations
  module Suggestors
    class Goal
      attr_reader :goal, :deposit_frequency, :excluded_automation_ids

      delegate :automation_eligible?, to: :goal

      def initialize(goal:, deposit_frequency:, excluded_automation_ids: [])
        @goal = goal
        @deposit_frequency = deposit_frequency
        @excluded_automation_ids = excluded_automation_ids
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
            goal.target_date.present? ? deposits_per_goal : nil,
          automation_instance_count:
            goal.target_date.present? ? deposits_per_goal : nil
        )
      end

      def deposits_per_goal
        AutosaveCalculator.new(
          frequency: deposit_frequency,
          target_date: goal.target_date,
          amount_in_cents: nil
        ).instance_count
      end

      # this is the total amount of money needed per deposit for the # of goal deposits
      def total_needed
        AutosaveCalculator.new(
          frequency: deposit_frequency,
          target_date: goal.target_date,
          amount_in_cents: (goal.target_amount_in_cents - goal.balance_in_cents)
        ).amount_in_cents_per_instance
      end

      # this is the recommended amount needed per deposit to meet your goal
      def amount_in_cents
        amt = total_needed - other_contribution_amount_in_cents
        amt < 0 ? 0 : amt
      end

      def other_disbursements
        @other_disbursements ||=
          AutomationDisbursement
            .where(target: goal, source_type: AutomationRule.name)
            .select do |ad|
              ad.source.automation.active? &&
                !ad.source.automation.id.in?(excluded_automation_ids)
            end
      end

      def other_contribution_amount_in_cents
        return 0 unless other_disbursements.present?

        other_disbursements.reduce(0) do |sum, disb|
          multiplier =
            multiplier_mapping
              .dig(disb.source.automation.frequency, deposit_frequency)
              .ceil(3)
          sum + (disb.amount_in_cents.to_f * multiplier).floor
        end
      end

      def total_other_contribution_over_time
        other_contribution_amount_in_cents * deposits_per_goal
      end

      def multiplier_mapping
        @multiplier_mapping ||= DepositFrequencyMapping.mapping
      end
    end
  end
end

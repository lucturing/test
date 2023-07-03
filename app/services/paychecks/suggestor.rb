module Paychecks
  class Suggestor
    attr_reader :account, :frequency

    def initialize(account:, frequency:)
      @account = account
      @frequency = frequency # paycheck frequency
    end

    def suggestions
      account
        .bills
        .flex
        .active
        .map do |bill|
          OpenStruct.new(
            to: bill.bill_reserve,
            total_needed_in_cents: total_needed_for(bill),
            amount_in_cents: amount_in_cents_for(bill),
            other_contribution_amount_in_cents:
              other_contribution_amount_in_cents_for(bill),
            total_other_contribution_over_time:
              total_other_contribution_over_time_for(bill),
            paycheck_instance_count: instance_count_for(bill)
          )
        end +
        account
          .goals
          .active
          .map do |goal|
            next unless goal.automation_eligible?
            OpenStruct.new(
              to: goal,
              total_needed_in_cents: total_needed_for(goal),
              amount_in_cents: amount_in_cents_for(goal),
              other_contribution_amount_in_cents:
                other_contribution_amount_in_cents_for(goal),
              total_other_contribution_over_time:
                total_other_contribution_over_time_for(goal),
              paycheck_instance_count: instance_count_for(goal)
            )
          end
          .compact
    end

    private

    def other_contribution_amount_in_cents_for(obj)
      other_disbursements =
        AutomationDisbursement
          .where(
            target: obj.is_a?(Bill) ? obj.bill_reserve : obj,
            source_type: PaycheckRule.name
          )
          .select { |ad| ad.source.paycheck.active? }
      return 0 unless other_disbursements.present?

      if obj.is_a?(Bill)
        other_disbursements.reduce(0) do |sum, disb|
          # dig in order of bill freq, then paycheck freq
          partner_per_bill_payment =
            (
              disb.amount_in_cents *
                denominator_mapping.dig(
                  disb.source.paycheck.frequency,
                  obj.frequency
                )
            ).to_i
          sum +
            partner_per_bill_payment *
              denominator_mapping.dig(obj.frequency, frequency)
        end
      elsif obj.is_a?(Goal)
        other_disbursements.reduce(0) do |sum, disb|
          # dig in order of bill freq, then paycheck freq
          denominator =
            denominator_mapping.dig(
              disb.source.paycheck.frequency.to_s,
              disb.source.paycheck.frequency.to_s
            ) || 1
          sum + (disb.amount_in_cents * (1.to_f / denominator)).floor
        end
      else
        0
      end
    end

    # default for bills finds the number of bill payments within the paycheck
    # frequency. Goals is the same every time since goals have no frequency
    def instance_count_for(obj, inverse: false)
      if obj.is_a?(Bill)
        if inverse
          denominator_mapping.dig(obj.frequency.to_s, frequency.to_s) || 1
        else
          # dig in order of paycheck freq, then bill freq
          denominator_mapping.dig(frequency.to_s, obj.frequency.to_s) || 1
        end
      else
        AutosaveCalculator.new(
          frequency: frequency,
          target_date: obj.target_date,
          amount_in_cents: (obj.target_amount_in_cents - obj.balance_in_cents)
        ).instance_count
      end
    end

    ## For goals, we figure out the # of payday instances cleanly.
    # for bills, we need to do the inverse of the denominator mapping
    # to get the number of payday instances
    def total_other_contribution_over_time_for(obj)
      if obj.is_a?(Bill)
        other_contribution_amount_in_cents_for(obj)
      else
        (
          instance_count_for(obj, inverse: true) *
            other_contribution_amount_in_cents_for(obj)
        ).to_i
      end
    end

    # this is the recommended amount needed per paycheck to meet your goal
    # this is the recommended amount needed per paycheck to meet your bill
    def amount_in_cents_for(obj)
      amt =
        if obj.is_a?(Goal)
          total_needed_for(obj) - other_contribution_amount_in_cents_for(obj)
        else
          total_needed_for(obj) - other_contribution_amount_in_cents_for(obj)
        end
      amt < 0 ? 0 : amt
    end

    # this is the total amount of money needed per paycheck to meet your bill
    # this is the total amount of money needed per paycheck to meet your goal
    def total_needed_for(obj)
      amt =
        if obj.is_a?(Bill)
          (obj.amount_in_cents.to_f / instance_count_for(obj)).ceil
        elsif obj.is_a?(Goal)
          AutosaveCalculator.new(
            frequency: frequency,
            target_date: obj.target_date,
            amount_in_cents: (obj.target_amount_in_cents - obj.balance_in_cents)
          ).amount_in_cents_per_instance
        else
          obj.amount_in_cents
        end
      amt < 0 ? 0 : amt
    end

    def denominator_mapping
      @denominator_mapping ||= PaydayFrequencyMapping.mapping
    end
  end
end

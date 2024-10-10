module AutomationInstances
  module DisbursementCalculators
    class BillRecommendation
      attr_reader :bill, :automation_instance, :available_amount

      delegate :account,
               :automation,
               :transaction_detection_range,
               to: :automation_instance

      def initialize(bill:, automation_instance:, available_amount:)
        @bill = bill
        @automation_instance = automation_instance
        @available_amount = available_amount
      end

      def amount_in_cents
        if predicted_balance_at_next_due_date >= obligation_at_next_due_date
          return 0
        end

        amortized_funding_amount.clamp(0, available_amount).ceil
      end

      def partial?
        amortized_funding_amount > available_amount
      end

      def funds_needed
        @funds_needed ||=
          obligation_at_next_due_date - predicted_balance_at_next_due_date
      end

      def amortized_funding_amount
        @amortized_funding_amount ||=
          funds_needed / (automations_before_next_due_date.zero? ? 1 : automations_before_next_due_date)
      end

      def incoming_automations
        # Find all automations that target this bill reserve
        @incoming_automations ||=
          account
          .automations
          .not_deleted
          .active
          .where.not(id: automation.id)
          .targeting(bill.bill_reserve)
      end

      def incoming_lunchlady_automation_counts
        incoming_automations.lunchlady.filter_map do |automation|
          # get eligible dates for the automation. This must include today
          # for the case a sibling automation is targeting this bill that is supposed
          # to trigger on the same date.
          dates =
            automation
            .derived_schedule_dates(force_include_today: true)
            .select { |date| date < next_due_date }

          next 0 if dates.empty?

          # Lunchlady automation instance count - include:
          # * Unprocessed existing instances that are within +/- BUFFER_DAYS
          #   of earliest & latest scheduled dates
          # * Unprocessed instances that are scheduled to run today
          # * Schedule dates for instances that have not yet been created

          process_on_range = (
            dates.min - AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
          )..(dates.max)

          # Get the number of generated, unprocessed instances within the range
          generated_count =
            automation
            .automation_instances
            .unprocessed
            .where(process_on: process_on_range)
            .count

          # add the count of scheduled dates that have not yet been created
          future_date_count = (dates - automation.automation_instances.pluck(:process_on)).count
          # get the # of automation instances for this automation that share the bill balance
          count = generated_count + future_date_count
          count.positive? && count
        end
      end

      def predicted_balance_at_next_due_date
        @predicted_balance_at_next_due_date ||=
          AutomationInstances::DisbursementCalculators::CatchUp.new(
            bill:,
            target_date: next_due_date
          ).predicted_balance_at_next_due_date
      end

      def bills_per_automation
        @bills_per_automation ||=
          begin
            bill_count = bill_and_automation_counts.bills_until_next_automation
            automation_count =
              bill_and_automation_counts.automations_until_next_bill

            # If there is one bill and the count is 2, then there are
            # 2 automations before the next bill is due
            # 1 * 1/2 = 0.5 bills until next automation

            # If there are 3 bills and the count is 2, then there are
            # 2 automations before the next set of 3 bills is due
            # 3 * 1/2 = 1.5 bills until next automation

            # If there are 3 bills and the count is 1, then there is
            # one automation left before the next set of 3 bills is due
            # 3 * 1/1 = 3 bills until next automation

            bill_count * (1 / automation_count.to_f)
          end
      end

      def bill_and_automation_counts
        @bill_and_automation_counts ||=
          begin
            bills_until_next_automation = 0
            loop_count = 0
            automation_count = 0
            next_automation_on = nil
            bill_payment_dates = []

            while bills_until_next_automation.zero? && loop_count < 52
              loop_count += 1
              next_automation_on =
                if next_automation_on
                  with_settlement_buffer(
                    automation.schedule_calc.date_after(
                      date: next_automation_on
                    )
                  )
                else
                  next_automation_date

                end

              bill_payment_dates = bill
                                   .schedule
                                   .filter_map do |date|
                next unless date && next_automation_on

                bp = bill.bill_payments.not_canceled.find_by(due_date: date)
                next if bp.present? && !bp.outstanding?

                d = Date.parse(date)
                next unless d <= next_automation_on

                date
              end
              bills_until_next_automation = bill_payment_dates.count

              # Do not add to the automation count if the bill is due on
              # the same day. This is because the automation on that day
              # may process after the bill is drafted from the account.
              unless bill.next_unpaid_due_date == next_automation_on
                automation_count += 1
              end
            end

            OpenStruct.new(
              bills_until_next_automation:,
              automations_until_next_bill: automation_count,
              bill_payment_dates:
            )
          end
      end

      def obligation_at_next_due_date
        @obligation_at_next_due_date ||= bill_and_automation_counts.bill_payment_dates.sum do |date|
          existing_payment = bill.bill_payments.not_canceled.find_by(original_due_date: date)
          existing_payment&.amount_in_cents || bill.amount_in_cents
        end || bill.amount_in_cents
      end

      def next_due_date
        @next_due_date ||=
          bill.schedule_calc.date_after(date: automation_instance.process_on) ||
          bill.next_unpaid_due_date
      end

      def next_automation_date
        @next_automation_date ||=
          with_settlement_buffer(
            automation_instance.automation.schedule_calc.date_after(
              date: automation_instance.process_on
            )
          )
      end

      def automations_before_next_due_date
        bill_and_automation_counts.automations_until_next_bill +
          incoming_lunchlady_automation_counts.sum
      end

      def with_settlement_buffer(date)
        # sometimes for yearly things, it runs out of dates
        return nil unless date

        if automation.source.is_a?(::RecurringTransfer) &&
           automation.source.ach_pull?
          BankingDaysFrom.new(from: date, days_to_add: 2, historical: true)
                         .calculate
        else
          date
        end
      end
    end
  end
end

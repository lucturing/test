# This class does not create a new Automation record, but
# generates creation args based on the provided source and
# subaccount IDs. Intended to suggest a fully-fleshed-out
# automation to the end user for a given source, targeting
# the bills & goals they select.

module Automations
  class AutoGenerator
    class SuggestionError < StandardError; end

    attr_reader :source, :subaccount_ids

    def initialize(subaccount_ids:, source:)
      @subaccount_ids = subaccount_ids
      @source = source
    end

    def creation_params
      automation_create_params
    end

    private

    def subaccounts
      @subaccounts ||= Subaccount.where(id: subaccount_ids)
    end

    def automation_create_params
      OpenStruct.new(
        account_id:,
        active: true,
        amount_in_cents:,
        automation_id_to_replace:,
        automation_type:,
        day_one:,
        day_two:,
        disbursement_strategy:,
        disbursement_suggestions:,
        fallback_to_ats:,
        frequency:,
        name:,
        owner_id:,
        source_id: automation_source.id,
        source_type: automation_source.class.name,
        starts_on: Date.current,
        # Used in the UI but should not be passed to creator class
        owner_name:,
        next_predicted_date:
      )
    end

    # Attributes
    def account_id
      @account_id ||= subaccounts.pluck(:account_id).tap do |ids|
        if ids.uniq.size > 1
          raise SuggestionError,
                'Subaccounts must all belong to the same account'
        end
      end.first
    end

    def amount_in_cents
      case source
      when PaycheckStream
        source.latest_amount_in_cents
      when Tran
        similar_txes.order(occurred_at: :desc).first.amount_in_cents
      else
        source.amount_in_cents
      end
    end

    def automation_id_to_replace
      return unless source.is_a?(Automation)

      source.id
    end

    def automation_source
      return source unless source.is_a?(Automation)

      source.source
    end

    def automation_type
      case source
      when PaycheckStream
        Paycheck.name
      when Automation
        source.type
      else
        RecurringDeposit.name
      end
    end

    def day_one
      if source.respond_to?(:day_one)
        source.day_one
      elsif source.is_a?(AutomationDisbursement)
        parent_automation.day_one
      elsif source.is_a?(Tran)
        tx_schedule.day_one
      end
    end

    def day_two
      if source.respond_to?(:day_two)
        source.day_two
      elsif source.is_a?(AutomationDisbursement)
        parent_automation.day_two
      elsif source.is_a?(Tran)
        tx_schedule.day_two
      end
    end

    def disbursement_strategy
      return source.disbursement_strategy if source.is_a?(Automation)

      Automation.disbursement_strategies[:lunchlady]
    end

    def disbursement_suggestions
      bill_reserves, goals = subaccounts.partition do |subaccount|
        subaccount.is_a?(BillReserve)
      end
      bill_reserves.map do |bill_reserve|
        Suggestors::Bill.new(
          bill: bill_reserve.bill,
          deposit_frequency: frequency,
          excluded_automation_ids: [automation_id_to_replace].compact
        ).suggestion.tap do |suggestion|
          # do not overwrite existing amounts
          if source.is_a?(Automation)
            existing_contribution = source
                                    .automation_rule_disbursements
                                    .targeting(bill_reserve)
            if existing_contribution.present?
              suggestion.amount_in_cents = existing_contribution.amount_in_cents
            end
          end
        end
      end +
        goals.map do |goal|
          Suggestors::Goal.new(
            goal:,
            deposit_frequency: frequency
          ).suggestion.tap do |suggestion|
            # do not overwrite existing amounts
            if source.is_a?(Automation)
              existing_contribution = source
                                      .automation_rule_disbursements
                                      .targeting(goal)
              if existing_contribution.present?
                suggestion.amount_in_cents = existing_contribution.amount_in_cents
              end
            end
            # Ensure we're never returning 0 as a suggested amount
            if suggestion.amount_in_cents.nil? || !suggestion.amount_in_cents.positive?
              suggestion.amount_in_cents = 1_00
            end
          end
        end + if source.is_a?(Automation)
                source.automation_rule_disbursements.where.not(
                  target_type: [BillReserve.name, Goal.name],
                  target_id: subaccount_ids
                ).map do |db|
                  OpenStruct.new(
                    to: db.target,
                    amount_in_cents: db.amount_in_cents,
                    total_needed_in_cents: nil,
                    other_contribution_amount_in_cents: nil,
                    total_other_contribution_over_time: nil,
                    paycheck_instance_count: nil,
                    automation_instance_count: nil
                  )
                end
              else
                []
              end
    end

    def fallback_to_ats
      return source.fallback_to_ats if source.is_a?(Automation)

      false
    end

    def frequency
      @frequency ||= begin
        return tx_schedule.frequency if source.is_a?(Tran)
        return source.frequency if source.respond_to?(:frequency)

        if source.is_a?(AutomationDisbursement)
          return parent_automation.frequency
        end

        nil
      end
    end

    def name
      if source.is_a?(AutomationDisbursement)
        "#{
          parent_automation.creator.first_name.possessive
        } automation to Team #{account.team.name}"
      elsif source.is_a?(PaycheckStream)
        source.suggested_automation_name
      elsif source.is_a?(RecurringTransfer)
        source.from.name
      else
        source.name
      end
    end

    def owner_id
      return source.owner_id if source.respond_to?(:owner_id)

      return parent_automation.owner_id if source.is_a?(AutomationDisbursement)

      nil
    end

    def owner_name
      return source.owner&.first_name if source.respond_to?(:owner)

      nil
    end

    def next_predicted_date
      case source
      when PaycheckStream
        source.next_occurrence_at
      when Tran
        tx_schedule.schedule.date_after(date: source.occurred_at)
      when AutomationDisbursement
        parent_automation.next_predicted_date
      when Automation
        source.next_predicted_date
      when RecurringTransfer
        source.schedule_calc.next_date
      else
        nil
      end
    end

    # Helpers
    def parent_automation
      return unless source.is_a?(AutomationDisbursement)

      @parent_automation ||= source.source.automation
    end

    def account
      @account ||= Account.find_by(id: account_id)
    end

    def tx_schedule
      @tx_schedule ||= RecurringDeposits::ScheduleDeriver.new(
        dates: similar_txes.map(&:occurred_at)
      ).tap do |schedule|
        unless DepositFrequencyMapping.mapping.key?(schedule.frequency)
          schedule.instance_variable_set(
            '@frequency',
            RecurringDeposits::ScheduleDeriver::EVERY_OTHER_WEEK
          )
        end
      end
    end

    def similar_txes
      @similar_txes ||=
        if source.is_a?(Tran)
          account
            .trans
            .where(occurred_at: 3.months.ago..Date.current)
            .not_microdeposit
            .credit
            .where(
              recurring_transfer_frequency: nil,
              transfer_id: nil,
              check_deposit_id: nil,
              recurring_item_stream_id: nil,
              incoming_ach_datum_id: nil
            )
            .where(
              name: source.name
            )
        end
    end
  end
end

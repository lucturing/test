module Subaccounts
  class AutomationSuggestions
    attr_reader :subaccount

    delegate :account, to: :subaccount

    def initialize(subaccount:)
      @subaccount = subaccount
    end

    def list
      account.automations.active.not_deleted.where.not(
        id: Automation.targeting(subaccount).select(:id)
      ).map do |automation|
        RecurringDeposits::Presenters::Suggestion.new(
          latest_tran: automation.trans.order(:occurred_at).last,
          source: automation,
          average_amount_in_cents: automation.amount_in_cents,
          frequency: automation.frequency,
          first_date: automation.trans.minimum(:occurred_at),
          next_predicted_date: automation.next_predicted_date,
          date_editable: false,
          tx_count: automation.trans.count
        )
      end
    end
  end
end

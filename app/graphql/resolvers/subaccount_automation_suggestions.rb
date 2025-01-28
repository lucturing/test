module Resolvers
  class AutomationDisbursementSuggestions < BaseResolver
    argument :account_id, ID, required: true
    argument :frequency, String, required: true
    argument :excluded_paycheck_ids,
             [ID],
             required: false,
             description: 'DEPRECATED'
    argument :excluded_automation_ids, [ID], required: false

    type [Types::AutomationDisbursementSuggestionType], null: true

    def resolve(
      account_id:,
      frequency:,
      excluded_paycheck_ids: [],
      excluded_automation_ids: []
    )
      return [] unless current_user
      account = current_user.accounts.find_by(id: account_id)

      return [] unless account.present?
      ::Automations::Suggestor.new(
        account: account,
        frequency: frequency,
        excluded_automation_ids:
          (
            excluded_automation_ids.map(&:to_i) +
              excluded_paycheck_ids.map(&:to_i)
          ).uniq.compact
      ).suggestions
    end
  end
end

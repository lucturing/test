module Resolvers
  class AutomationAutoSuggestions < BaseResolver
    description 'Given a list of subaccount IDs, returns a list of suggested new and updated automations'
    argument :subaccount_ids, [ID], required: true
    argument :exclude_automation_ids, [ID], required: false

    type [Types::AutomationAutoSuggestionType], null: true

    def resolve(
      subaccount_ids:,
      exclude_automation_ids: []
    )
      return [] unless current_user

      subaccounts = current_user.subaccounts.where(id: subaccount_ids)

      return [] unless subaccounts.present?

      account = subaccounts.map(&:account).uniq.tap do |accounts|
        if accounts.size > 1
          return [] # Subaccounts must all belong to the same account
        end
      end.first

      return [] if account.blank?

      RecurringDeposits::Suggestions.new(
        account:,
        include_paycheck_streams: true
      ).list.map do |suggestion|
        ::Automations::AutoGenerator.new(
          subaccount_ids:,
          source: suggestion.source
        ).creation_params
      end + account.automations.active.not_deleted.where.not(
        id: exclude_automation_ids
      ).map do |automation|
        ::Automations::AutoGenerator.new(
          subaccount_ids:,
          source: automation
        ).creation_params
      end
    end
  end
end

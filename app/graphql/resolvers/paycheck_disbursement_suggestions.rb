module Resolvers
  class PaycheckDisbursementSuggestions < BaseResolver
    argument :account_id, ID, required: true
    argument :frequency, String, required: true
    argument :excluded_paycheck_ids, [ID], required: false

    type [Types::PaycheckDisbursementSuggestionType], null: true

    def resolve(account_id:, frequency:, excluded_paycheck_ids: [])
      return [] unless current_user
      account = current_user.accounts.find_by(id: account_id)

      return [] unless account.present?
      ::Paychecks::Suggestor.new(
        account: account,
        frequency: frequency,
        excluded_paycheck_ids: excluded_paycheck_ids.map(&:to_i)
      ).suggestions
    end
  end
end

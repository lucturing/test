module Resolvers
  class PaycheckDisbursementSuggestions < BaseResolver
    argument :account_id, ID, required: true
    argument :frequency, String, required: true

    type [Types::PaycheckDisbursementSuggestionType], null: true

    def resolve(account_id:, frequency:)
      return [] unless current_user
      account = current_user.accounts.find_by(id: account_id)

      return [] unless account.present?
      ::Paychecks::Suggestor.new(account: account, frequency: frequency)
        .suggestions
    end
  end
end

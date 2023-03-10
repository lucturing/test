module Resolvers
  class BillSuggestions < BaseResolver
    argument :sources, [Types::Input::BillSuggestionSourceType], required: false

    type [Types::BillSuggestionType], null: true

    def resolve(sources: [])
      return [] unless current_user

      queryable_sources = []
      if sources.present?
        sources.map do |s|
          obj =
            if s.obj_type == 'Counterparty'
              ::Counterparty.find_by(id: s.obj_id, creator_id: current_user.id)
            elsif s.obj_type == 'Account'
              current_user.accounts.open.find_by(id: s.obj_id)
            end
          queryable_sources << obj if obj
        end
      else
        queryable_sources =
          ::Counterparty
            .plaid
            .where(linked: true, creator_id: current_user.id)
            .to_a
        current_user.accounts.open.map { |a| queryable_sources << a }
      end
      RecurringItemStream
        .where(source: queryable_sources)
        .map { |prs| BillSuggestion.new(plaid_recurring_stream: prs) }
    end
  end
end

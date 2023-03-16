module Resolvers
  class BillSuggestions < BaseResolver
    argument :sources, [Types::Input::BillSuggestionSourceType], required: false
    argument :team_id, ID, required: false

    type [Types::BillSuggestionType], null: true

    def resolve(sources: [], team_id: nil)
      return [] unless current_user
      team = team_id ? current_user.teams.find_by(id: team_id) : nil

      if sources.present?
        ::Bills::SuggestionQuery.from_sources(
          sources:
            ::Bills::SuggestionQuery.user_filtered_sources(
              user: current_user,
              sources: sources
            )
        )
      else
        ::Bills::SuggestionQuery.from_sources(
          sources:
            ::Bills::SuggestionQuery.sources_for_user(
              user: current_user,
              team: team
            )
        )
      end
    end
  end
end

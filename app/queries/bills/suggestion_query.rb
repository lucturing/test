module Bills
  class SuggestionQuery
    class << self
      def from_sources(sources:)
        RecurringItemStream
          .where(source: sources)
          .bill_suggestions
          .not_promoted
          .not_archived
          .active
          .map { |prs| BillSuggestion.new(plaid_recurring_stream: prs) }
      end

      def user_filtered_sources(user:, sources:)
        queryable_sources = []
        sources.map do |s|
          obj =
            if s.obj_type == 'Counterparty'
              ::Counterparty.find_by(id: s.obj_id, creator_id: user.id)
            elsif s.obj_type == 'Account'
              user.accounts.open.find_by(id: s.obj_id)
            end
          queryable_sources << obj if obj
        end
      end

      def sources_for_user(user:, team: nil)
        queryable_sources =
          ::Counterparty.plaid.where(linked: true, creator_id: user.id).to_a
        if team && team.members.map(&:id).include?(user.id)
          team.accounts.open.map { |a| queryable_sources << a }
        else
          user.accounts.open.map { |a| queryable_sources << a }
        end
        queryable_sources
      end
    end
  end
end

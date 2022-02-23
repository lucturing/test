module Conversations
  class Finder
    attr_reader :search_criteria, :convos

    def initialize(search_criteria:, convos:)
      @search_criteria = search_criteria
      @convos = convos
    end

    def search
      if search_criteria.include?('user:')
        criteria = search_criteria.gsub(/user: ?/, '')

        return empty_response unless criteria.present?

        user_ids =
          PfmUser
            .where(
              'first_name ilike ? OR last_name ilike ? OR email ilike ?',
              "%#{criteria}%",
              "%#{criteria}%",
              "%#{criteria}%"
            )
            .map(&:user)
            .compact
            .map(&:id)

        return empty_response if user_ids.empty?

        convos =
          convos
            .joins(:user_conversations)
            .where(user_conversations: { user_id: user_ids })
      elsif search_criteria.include?('conversation:')
        criteria =
          search_criteria.gsub('conversation: ', '').gsub('conversation:', '')

        convos.where(
          'subject ilike ? OR label ilike ? OR sublabel ilike ?',
          "%#{criteria}%",
          "%#{criteria}%",
          "%#{criteria}%"
        )
      end
    end
  end
end

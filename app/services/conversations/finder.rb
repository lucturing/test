module Conversations
  class Finder
    attr_reader :search_criteria, :convos

    def initialize(search_criteria:, convos:)
      @search_criteria = search_criteria
      @convos = convos
    end

    def strip_criteria(type)
      search_criteria.gsub("#{type}: ", '').gsub("#{type}:", '')
    end

    def search
      if search_criteria.include?('user:')
        criteria = strip_criteria('user')
        user_ids =
          ::PfmUser
            .where(
              'first_name ilike ? OR last_name ilike ? OR email ilike ?',
              "%#{criteria}%",
              "%#{criteria}%",
              "%#{criteria}%"
            )
            .map(&:user)
            .compact
            .map(&:id)

        convos
          .joins(:user_conversations)
          .where(user_conversations: { user_id: user_ids })
      elsif search_criteria.include?('conversation:')
        criteria = strip_criteria('conversation')

        convos.where(
          'subject ilike ? OR label ilike ? OR sublabel ilike ?',
          "%#{criteria}%",
          "%#{criteria}%",
          "%#{criteria}%"
        )
      else
        convos
      end
    end
  end
end

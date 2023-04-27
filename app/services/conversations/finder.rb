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
        Conversation
          .joins(:users)
          .where(
            'users.first_name ilike ? OR users.last_name ilike ? OR users.email ilike ?',
            "%#{criteria}%",
            "%#{criteria}%",
            "%#{criteria}%"
          )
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

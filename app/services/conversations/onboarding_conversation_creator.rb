module Conversations
  class OnboardingConversationCreator
    attr_reader :source, :team, :body, :subject, :errors

    def initialize(source:, team:, body:, subject:)
      @source = source
      @team = team || source.try(:account)&.team
      @body = body
      @subject = subject
      @errors = []
    end

    def process
      if conversation.persisted?
        @errors << "Conversation already exists for this #{source.class}"
        return
      end

      conversation.update(
        subject:,
        chat_enabled: true,
        helpdesk: false,
        user_ids: team&.members&.pluck(:id),
        code: Conversation::GENERAL_CODE,
        label: 'Onboarding',
        sublabel: "First #{source.class}"
      )

      creator.process
      if creator.errors.present?
        @errors += creator.errors
        return false
      end
      conversation.reload.comments.exists?
    end

    private

    def conversation
      @conversation ||= Conversation.find_or_initialize_by(
        source:,
        team_id: team&.id
      )
    end

    def creator
      @creator ||=
        Conversations::CommentCreator.new(
          conversation:,
          auto_respond: false,
          creator: Admin.system_account,
          params: {
            body:,
            subject:,
            source_id: source.id,
            source_type: source.class.name,
            team_id: team&.id,
            helpdesk: false,
            chat_enabled: true
          }
        )
    end
  end
end

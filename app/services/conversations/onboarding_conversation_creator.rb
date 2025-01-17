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
      return if team.individual?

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

      comment = conversation.comments.create(
        creator: Admin.sam,
        body:
      )

      comment.persisted?.tap do |success|
        unless success
          ErrorLog.create(
            location: "#{self.class}#process",
            data: {
              source_id: source.id,
              source_type: source.class,
              team_id: team&.id,
              conversation_id: conversation.id,
              comment_id: comment.id,
              errors: comment.errors.full_messages
            },
            message: "Failed to create onboarding comment for #{source.class.name}"
          )
        end
      end
    end

    private

    def conversation
      @conversation ||= Conversation.find_or_initialize_by(
        source:,
        team_id: team&.id
      )
    end
  end
end

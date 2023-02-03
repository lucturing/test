module ChangeRequests
  class ConversationCreator
    attr_reader :request, :body, :subject, :creator, :errors

    def initialize(request:, body:, subject:, creator:)
      @request = request
      @body = body
      @subject = subject
      @creator = creator
      @errors = []
    end

    def process
      if request.conversation.present?
        @errors << 'Conversation already exists for this change request'
      end

      return if errors.present?

      request
        .create_conversation(
          chat_enabled: true,
          subject: subject,
          helpdesk: true,
          code: Conversation::SUPPORT_CODE,
          assigned_admin_id: creator.is_a?(Admin) ? creator.id : nil,
          users: [request.user]
        )
        .tap do |convo|
          convo.comments.create(creator: creator, body: body)
          admin_note = <<~NOTE
            User submitted an information change request:
            [Change request ##{request.id}][#{jarvis_url}/change-request/show?id=#{request.id}]
          NOTE
          convo.admin_notes.create(
            creator: creator.is_a?(Admin) ? creator : Admin.system_account,
            body: admin_note
          )
        end
    end

    private

    def jarvis_url
      @jarvis_url ||= ENV.fetch('JARVIS_URL', 'https://jarvis.askzeta.com')
    end
  end
end

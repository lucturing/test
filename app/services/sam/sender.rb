module Sam
  class Sender
    attr_reader :comment

    delegate :conversation, :flagged_for_sam?, to: :comment

    def initialize(comment:)
      @comment = comment
    end

    def process
      return unless flagged_for_sam?
      unless response.success?
        ErrorLog.create(
          location: "#{self.class}#process",
          source: comment,
          message: 'Sam could not respond to comment',
          data: response.data.to_h,
          escalation: ErrorLog::SRE_ESCALATION
        )
        Conversations::Autoresponder.new(conversation: comment.conversation)
          .respond_with_default
        return false
      end

      comment.update(sam_processed_at: Time.current)

      Sam::ReceiptVerificationJob
        .set(wait: 10.minutes)
        .perform_later(comment_id: comment.id)
    end

    def response
      @response ||=
        Client.new.ask(
          data: {
            user_chat_text: comment.body,
            comment_id: comment.id,
            conversation_id: conversation.id,
            user_id: comment.creator_id,
            webhook_url:
              "https://#{ENV['HOST']}/webhooks/sam?comment_id=#{comment.id}"
          }
        )
    end
  end
end

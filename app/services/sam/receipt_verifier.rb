module Sam
  class ReceiptVerifier
    TIMEOUT_IN_MINUTES = 10
    attr_reader :comment
    delegate :conversation, to: :comment

    def initialize(comment:)
      @comment = comment
    end

    def process
      return true if comment.sam_responded?
      if conversation.sam_disabled_at? || conversation.closed? ||
           conversation.resolved_at?
        return true
      end
      return false unless comment.flagged_for_sam? && comment.sam_processed_at?
      unless comment.sam_processed_at < TIMEOUT_IN_MINUTES.minutes.ago
        return false
      end

      if subsequent_sam_responses.present?
        comment.update(
          receipt_verification_run_at: Time.current,
          sam_responded: true
        )
        true
      else
        send_autoresponder_and_retry
        false
      end
    end

    private

    def subsequent_sam_responses
      @subsequent_sam_responses ||=
        conversation.comments.from_sam.where(
          'created_at > ?',
          comment.created_at
        )
    end

    def send_autoresponder_and_retry
      ErrorLog.create(
        location: "#{self.class}#process",
        source: comment,
        message:
          "Comment did not receive response from Sam within #{TIMEOUT_IN_MINUTES} minutes",
        data: {
          comment_id: comment.id,
          conversation_id: conversation.id,
          user_id: comment.creator_id,
          sam_processed_at: comment.sam_processed_at
        },
        escalation: 'none'
      )

      # Only send the autoresponder once per comment max
      unless comment.receipt_verification_run_at?
        Conversations::Autoresponder.new(conversation: conversation)
          .respond_with_default
      end

      comment.update(receipt_verification_run_at: Time.current)
      Sam::SenderJob.perform_later(comment_id: comment.id)
    end
  end
end

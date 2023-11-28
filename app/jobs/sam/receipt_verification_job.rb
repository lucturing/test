module Sam
  class ReceiptVerificationJob < ActiveJob::Base
    queue_as :chatbot

    def perform(comment_id:)
      comment = Comment.find_by(id: comment_id)
      raise SafeJobRetryError unless comment
      return unless comment.sam_processed_at?

      threshold = Sam::ReceiptVerifier::TIMEOUT_IN_MINUTES.minutes.ago

      # Handle any millisecond-level race conditions 🙃
      unless comment.sam_processed_at.before? threshold
        raise SafeJobRetryError,
              "#{Sam::ReceiptVerifier::TIMEOUT_IN_MINUTES} minutes have not yet passed"
      end

      Sam::ReceiptVerifier.new(comment: comment).process
    end
  end
end

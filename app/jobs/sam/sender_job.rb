module Sam
  class SenderJob < ActiveJob::Base
    queue_as :chatbot

    def perform(comment_id:)
      comment = Comment.find_by(id: comment_id)
      raise SafeJobRetryError unless comment

      Sam::Sender.new(comment: comment).process
    end
  end
end

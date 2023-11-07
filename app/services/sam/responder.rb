module Sam
  class Responder
    attr_reader :record, :comment, :data

    delegate :conversation, to: :comment

    def initialize(record:)
      @record = record
      @data = OpenStruct.new(record.params)
    end

    def comment
      @comment ||= Comment.find_by(id: record.params['comment_id'])
    end

    def respond_with_default
      Conversations::Autoresponder.new(conversation: comment.conversation)
        .respond_with_default
    end

    def process
      return unless comment&.flagged_for_sam?
      return if conversation.sam_disabled_at.present?

      if data.llm_response.to_s.empty?
        respond_with_default
        ExternalApiLog.create(
          code: 'sam-feedback',
          response_data: data.to_h,
          source: comment
        )
        return false
      end

      if data.llm_response&.downcase == 'human'
        respond_with_default
        conversation.update(sam_disabled_at: Time.current)
        ExternalApiLog.create(
          code: 'sam-feedback',
          response_data: data.to_h,
          source: comment
        )
        return false
      end

      response_comment.save
      comment.update(sam_processed_at: Time.current)
    end

    def response
      @response ||= Client.new.ask(comment.body)
    end

    def comment_type
      conversation.users.any?(&:team_member?) ? 'sam-no-feedback' : 'sam'
    end

    def response_comment
      @response_comment ||=
        Comment.new(
          body: data.llm_response,
          comment_type: comment_type,
          creator: Admin.system_account,
          conversation: conversation,
          external_api_log:
            ExternalApiLog.new(
              code: 'sam-feedback',
              response_data: data.to_h,
              source: comment
            )
        )
    end
  end
end

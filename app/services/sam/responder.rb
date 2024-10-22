module Sam
  class Responder
    ADMIN_RESPONSE_BUFFER = 24.hours.freeze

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
      if conversation.admin_last_response_at&.after?(ADMIN_RESPONSE_BUFFER.ago)
        return
      end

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
        unless conversation.comments.where(creator_type: Admin.name).any?
          respond_with_default
        end
        comment.update(
          sam_responded: true,
          receipt_verification_run_at: Time.current
        )
        conversation.update(sam_disabled_at: Time.current)
        ExternalApiLog.create(
          code: 'sam-feedback',
          response_data: data.to_h,
          source: comment
        )
        return false
      end

      should_show_disclaimer = conversation.comments.from_sam.empty?
      should_show_faqs =
        !response_comment.body.to_s.include?('askzeta.com/help')

      response_comment.save
      comment.update(
        sam_processed_at: Time.current,
        sam_responded: true,
        receipt_verification_run_at: Time.current
      )

      # Show disclaimer on first SAM comment back.
      return unless should_show_disclaimer
      return unless disclaimer_comment.save

      # show FAQs if the first SAM comment doesnt include links to FAQs
      faqs_comment.save if should_show_faqs
    end

    def response
      @response ||= Client.new.ask(comment.body)
    end

    def comment_type
      'sam-no-feedback'
    end

    def response_comment
      @response_comment ||=
        Comment.new(
          body: data.llm_response,
          comment_type:,
          creator: Admin.sam,
          conversation:,
          external_api_log:
            ExternalApiLog.new(
              code: 'sam-feedback',
              response_data: data.to_h,
              source: comment
            )
        )
    end

    def disclaimer_comment
      @disclaimer_comment ||=
        Comment.new(
          body:
            "Just a heads up, I'm still being trained for accuracy and attitude. All of my answers are reviewed by one of our human Concierges.",
          creator: Admin.system_account,
          conversation:
        )
    end

    def faqs_comment
      @faqs_comment ||=
        Comment.new(
          body: 'See our FAQs.',
          creator: Admin.system_account,
          conversation:,
          link_target: 'https://www.askzeta.com/help'
        )
    end
  end
end

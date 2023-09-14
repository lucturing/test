module Conversations
  class CommentCreator
    attr_reader :params,
                :comments,
                :conversation,
                :creator,
                :errors,
                :auto_respond

    def initialize(
      params:,
      conversation: nil,
      creator:,
      skip_notifications: false,
      auto_respond: false
    )
      @params = OpenStruct.new(params)
      @conversation = conversation
      @creator = creator
      @auto_respond = auto_respond
      @errors = []
    end

    def process
      # instances of a new comment about a source (trans, bill, goal, etc.)
      # the conversation ID may not be provided, if the source is (and its valid)
      # then the source's existing conversation takes precedence (if it exists).
      if conversation.nil? && source && source.conversation.present?
        @conversation = source.conversation
      end

      validate
      return false if errors.any?

      conversation.present? ? update_conversation : create_conversation

      return false if errors.any?
      create_comments

      # reopen any closed convos and mark it unread for CX
      if conversation.helpdesk
        conversation.reopen!
        conversation.update(status: 'unread')
      end

      if auto_respond
        responder = Conversations::Autoresponder.new(conversation: conversation)
        responder.process
        if responder.comments.present?
          @comments << responder.comments
          @comments.flatten!
        end
      end
    end

    def validate
      unless creator.is_a?(User) || creator.is_a?(Admin)
        @errors << { creator: 'A comment creator must be a user or an admin.' }
      end

      if params.source_id && source.nil?
        @errors << { source_id: 'That source reference could not be found.' }
      end

      if source && source.respond_to?(:can_be_commented_on_by?) &&
           !source.can_be_commented_on_by?(creator)
        @errors << { source_id: 'This user cannot comment on this object.' }
      end

      if conversation && conversation.user_ids.exclude?(creator.id)
        @errors << {
          conversation_id: 'This user cannot participate in this conversation.'
        }
      end

      if params.link_message.present? && params.link_target.blank?
        @errors << { link_target: 'A link message must have a link target.' }
      end
      if params.link_target.present? && params.link_message.blank?
        @errors << { link_message: 'A link target must have a link message.' }
      end
    end

    private

    def source
      return nil unless params.source_id && params.source_type
      @source ||= params.source_type.constantize.find_by(id: params.source_id)
    end

    def create_comments
      return @comments if @comments.present?
      @comments =
        conversation.comments.create(
          [
            {
              body: params.body,
              creator: creator,
              skip_subscription_update: true,
              asset_key: params.asset&.key,
              asset_type: params.asset&.type
            },
            if params.link_target.present? && params.link_message.present?
              {
                body: params.link_message,
                link_target: params.link_target,
                creator: creator,
                skip_notifications: true
              }
            else
              nil
            end
          ].compact
        )
      comments.map do |comment|
        comment.comment_read_receipts.create(
          user: creator,
          read_at: Time.current
        )
      end
    end

    def create_conversation
      return if conversation&.persisted?

      @conversation =
        Conversation.new(
          source: source,
          chat_enabled:
            params.chat_enabled || params.body.include?('@') || source.nil?,
          subject: params.subject || 'Hey...',
          helpdesk: params.helpdesk,
          team_id: params.team_id,
          users: [creator, *User.where(id: params.user_ids)].uniq,
          code:
            if params.helpdesk
              Conversation::SUPPORT_CODE
            else
              Conversation::GENERAL_CODE
            end
        )
      unless conversation.valid? && conversation.save
        @errors << {
          conversation.errors.first.attribute =>
            conversation.errors.first.message
        }
      end
    end

    def update_conversation
      conversation.update(
        chat_enabled: params.chat_enabled || params.body.include?('@')
      )
      if params.team_id.present? && conversation.team_id != params.team_id
        conversation.update(team_id: params.team_id)
      end
      if conversation.helpdesk &&
           conversation.code.in?(
             [Conversation::GENERAL_CODE, Conversation::PRODUCT_CODE]
           )
        conversation.update(code: Conversation::SUPPORT_CODE)
      end
      conversation.user_conversations.update_all(deleted_at: nil)
    end
  end
end

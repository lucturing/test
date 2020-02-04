module Mutations
  class CreateComment < BaseMutation
    description 'Creates a comment and its conversation'

    field :comment, Types::CommentType, null: true
    field :errors, [Types::ErrorType], null: true

    argument :source_id, ID, required: false, description: 'Should be present with sourceId when leaving a comment outside of an existing conversation'
    argument :source_type, String, required: false, description: 'Should be present with sourceType when leaving a comment outside of an existing conversation'
    argument :body, String, required: true, description: 'The comment that should be saved.'
    argument :conversation_id, ID, required: false, description: 'Should be present when replying to an established convo.'

    def resolve(source_id: nil, source_type: nil, body:, conversation_id: nil)
      return OpenStruct.new(comment: nil, errors: [error_response('user', 'must be signed in')]) unless current_user
      comment = nil

      if source_type.present? && source_id.present?
        source = source_type.constantize.find_by(id: source_id)
        return OpenStruct.new(
          comment: nil,
          errors: [error_response('source_id', "could not be found for #{source_type}")]
        ) unless source

        return OpenStruct.new(
          comment: nil,
          errors: [error_response('source_type', "is not eligible for comments")]
        ) unless source.respond_to?(:can_be_commented_on_by?) && source.can_be_commented_on_by?(current_user)

        convo = if conversation_id
          Conversation.find_by(id: conversation_id)
        else
          source.conversation
        end

        return OpenStruct.new(
          comment: nil,
          errors: [error_response('user', "cannot participate in the conversation")]
        ) if convo && !convo.user_ids.include?(current_user.id)

        if convo.nil?
          convo = Conversation.create(
            source_id: source.id,
            source_type: source.class,
            chat_enabled: body.include?('@'),
            title: source.convo_title
          )
          convo.user_conversations.create(user: current_user)
          convo.user_conversations.create(user: current_user.partner) if current_user.partner
        elsif convo
          # escalates it to the messaging center & makes sure both users can see it
          convo.update(chat_enabled: true) if body.include?('@')
        end

        comment = Comment.create(
          body: body,
          creator: current_user,
          conversation: convo
        )
      elsif conversation_id.present?
        convo = Conversation.find_by(id: conversation_id)
        return OpenStruct.new(
          comment: nil,
          errors: [error_response('conversation_id', "could not be found.")]
        ) unless convo

        return OpenStruct.new(
          comment: nil,
          errors: [error_response('user', "cannot participate in the conversation")]
        ) if convo && !convo.user_ids.include?(current_user.id)

        comment = Comment.create(
          body: body,
          creator: current_user,
          conversation: convo
        )

        # escalates it to the messaging center & makes sure both users can see it
        convo.update(chat_enabled: true) if body.include?('@')
      else
        return OpenStruct.new(
          comment: nil,
          errors: [error_response('conversation_id', 'must be present')]
        )
      end

      if comment.persisted?
        comment.comment_read_receipts.create(
          user_id: current_user.id,
          read_at: Time.now.utc,
          comment: comment
        )

        OpenStruct.new(comment: comment, errors: [])
      else
        OpenStruct.new(comment: comment, errors: model_errors(comment))
      end
    end
  end
end

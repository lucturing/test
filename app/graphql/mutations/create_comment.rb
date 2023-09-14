module Mutations
  class CreateComment < BaseMutation
    description 'Creates a comment and its conversation'

    field :comments, [Types::CommentType], null: true
    field :errors, [Types::ErrorType], null: true

    argument :source_id,
             ID,
             required: false,
             description:
               'Should be present with sourceType when leaving a comment outside of an existing conversation'
    argument :source_type,
             String,
             required: false,
             description:
               'Should be present with sourceId when leaving a comment outside of an existing conversation'
    argument :body,
             String,
             required: true,
             description: 'The comment that should be saved.'
    argument :conversation_id,
             ID,
             required: false,
             description:
               'Should be present when replying to an established convo.'
    argument :user_ids,
             [ID],
             required: false,
             description:
               'IDs of users that should be involved in the conversation'
    argument :helpdesk,
             Boolean,
             required: false,
             description: 'If this conversation includes Zeta support'
    argument :chat_enabled,
             Boolean,
             required: false,
             description:
               'If this conversation should appear in the messaging center'
    argument :subject,
             String,
             required: false,
             description: 'The subject of a conversation if needed'
    argument :link_target,
             String,
             required: false,
             description: 'URL for an optional link appended to this comment'
    argument :link_message,
             String,
             required: false,
             description: 'Copy for an optional link appended to this comment'
    argument :asset,
             Types::Input::AssetInputType,
             required: false,
             description: 'An image to attach to this comment'
    argument :team_id,
             ID,
             required: false,
             description:
               'The ID of the team this user is creating a conversation for'

    def resolve(
      source_id: nil,
      source_type: nil,
      body:,
      conversation_id: nil,
      helpdesk: false,
      user_ids: [],
      chat_enabled: nil,
      subject: nil,
      link_target: nil,
      link_message: nil,
      asset: OpenStruct.new,
      team_id: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            comments: [],
            errors: [error_response('current_user', 'must be signed in')]
          )
        )
      end

      convo =
        if conversation_id.present?
          Conversation.find_by(id: conversation_id)
        else
          nil
        end

      if conversation_id.present? && convo.nil?
        return(
          OpenStruct.new(
            comments: [],
            errors: [error_response('conversation_id', 'could not be found')]
          )
        )
      end

      creator =
        Conversations::CommentCreator.new(
          conversation: convo,
          auto_respond: true,
          creator: current_user,
          params: {
            source_id: source_id,
            source_type: source_type,
            body: body,
            link_target: link_target,
            link_message: link_message,
            asset: asset,
            team_id: team_id,
            helpdesk: helpdesk,
            chat_enabled: chat_enabled,
            subject: subject,
            user_ids: user_ids
          }
        )
      creator.process
      if creator.errors.present?
        return(
          OpenStruct.new(
            comments: [],
            errors:
              creator.errors.map do |err|
                error_response(err.keys.first, err.values.first)
              end
          )
        )
      end

      # ONLY trigger subscription update for 1 of the multiple comments potentially created
      creator.comments.first.skip_subscription_update = false
      creator.comments.first.instrument_create

      OpenStruct.new(comments: creator.comments.sort_by(&:id), errors: [])
    end
  end
end

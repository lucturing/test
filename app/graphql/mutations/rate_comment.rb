module Mutations
  class RateComment < BaseMutation
    description 'Rates a comment'

    field :comments, [Types::CommentType], null: true
    field :errors, [Types::ErrorType], null: true

    argument :body,
             String,
             required: false,
             description: 'The comment that should be saved.'
    argument :comment_id,
             ID,
             required: true,
             description: 'The ID of the comment being rated'
    argument :rating,
             Integer,
             required: true,
             description: 'The integer rating of the commment, 0 or 1'

    def resolve(body: nil, comment_id:, rating:)
      unless current_user
        return(
          OpenStruct.new(
            comments: [],
            errors: [error_response('current_user', 'must be signed in')]
          )
        )
      end
      comment = Comment.find_by(id: comment_id)
      if !comment || comment.conversation.user_ids.exclude?(current_user.id)
        return(
          OpenStruct.new(
            comments: [],
            errors: [error_response('conversation_id', 'could not be found')]
          )
        )
      end

      if comment.external_api_log
        comment.external_api_log.update(
          response_data:
            comment.external_api_log.response_data.merge(rating: rating)
        )
      end
      comment.update(user_rating: rating, user_rated_at: Time.current)
      comment.conversation.update(sam_disabled_at: Time.current)

      comments = []
      if body.to_s.present?
        comments <<
          comment.conversation.comments.create(
            {
              body: body,
              creator: current_user,
              skip_subscription_update: false
            }
          )
      end

      responder =
        Conversations::Autoresponder.new(conversation: comment.conversation)
      responder.respond_as_sam if rating === 0

      OpenStruct.new(comments: comments + responder.comments, errors: [])
    end
  end
end

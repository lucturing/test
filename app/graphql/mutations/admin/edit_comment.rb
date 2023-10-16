module Mutations
  module Admin
    class EditComment < BaseMutation
      argument :id,
               ID,
               required: true,
               description: "The ID of the comment we're editing"
      argument :cx_rating,
               Integer,
               required: false,
               description:
                 "To flag comments as 'good' or 'bad'. 0 is bad, 1 is good."

      field :comment, Types::AdminCommentType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, cx_rating: nil)
        unless current_admin
          return(
            OpenStruct.new(
              content_update: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        comment = Comment.find(id)
        unless comment
          return(
            OpenStruct.new(
              content_update: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if comment.external_api_log
          comment.external_api_log.update(
            response_data:
              comment.external_api_log.response_data.merge(cx_rating: cx_rating)
          )
        end

        comment.update(cx_rating: cx_rating)

        OpenStruct.new(comment: comment, errors: [])
      end
    end
  end
end

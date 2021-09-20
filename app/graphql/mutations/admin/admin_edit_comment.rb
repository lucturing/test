module Mutations
  module Admin
    class AdminEditComment < BaseMutation
      description 'Edit a comment'

      argument :id, ID, required: true
      argument :asset_type, String, required: false

      field :comment, Types::AdminCommentType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, asset_type: nil)
        return OpenStruct.new(comment: nil, errors: []) unless current_admin

        comment = Comment.find_by(id: id)

        unless comment
          return(
            OpenStruct.new(
              comment: nil,
              errors: [error_response('comment', 'could not be found')]
            )
          )
        end

        if asset_type.present?
          if comment.update(asset_type: asset_type)
            OpenStruct.new(comment: comment, errors: [])
          else
            OpenStruct.new(comment: comment, errors: model_errors(comment))
          end
        else
          OpenStruct.new(
            comment: nil,
            errors: [error_response('asset_type', 'was not provided')]
          )
        end
      end
    end
  end
end

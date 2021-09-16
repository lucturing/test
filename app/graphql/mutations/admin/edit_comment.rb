module Mutations
  module Admin
    class EditComment < BaseMutation
      description 'Edit a comment'

      argument :id, ID, required: true
      argument :asset_key, String, required: true
      argument :asset_type, String, required: true

      field :comment, Types::AdminCommentType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, asset_key:, asset_type:)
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

        update_params = { asset_key: asset_key, asset_type: asset_type }

        if comment.update(update_params)
          OpenStruct.new(comment: comment, errors: [])
        else
          OpenStruct.new(comment: comment, errors: model_errors(comment))
        end
      end
    end
  end
end

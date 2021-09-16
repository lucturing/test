module Mutations
  class EditComment < BaseMutation
    description 'Edit a comment'

    argument :id, ID, required: true
    argument :body, String, required: false
    argument :asset,
             Types::Input::AssetInputType,
             required: false,
             description: 'An asset to attach to this comment'

    field :comment, Types::CommentType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, body: nil, asset: OpenStruct.new)
      return OpenStruct.new(comment: nil, errors: []) unless current_user

      comment = current_user.authored_comments.find_by(id: id)

      unless comment
        return(
          OpenStruct.new(
            comment: nil,
            errors: [error_response('comment', 'could not be found')]
          )
        )
      end

      update_params = {
        body: body,
        asset_key: asset.key,
        asset_type: asset.type
      }.compact

      if comment.update(update_params)
        OpenStruct.new(comment: comment, errors: [])
      else
        OpenStruct.new(comment: comment, errors: model_errors(comment))
      end
    end
  end
end

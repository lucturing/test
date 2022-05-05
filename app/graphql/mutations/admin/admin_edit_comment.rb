module Mutations
  module Admin
    class AdminEditComment < BaseMutation
      description 'Edit a comment'

      argument :id, ID, required: true
      argument :asset_type, String, required: false

      argument :asset,
               Types::Input::AssetInputType,
               required: false,
               description: 'An asset to attach to this comment'

      field :comment, Types::AdminCommentType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, asset_type: nil, asset: OpenStruct.new)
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

        if asset.present? && asset_type == nil
          comment.update(asset_key: asset.key, asset_type: asset.type)

          return OpenStruct.new(comment: comment.reload, errors: [])
        end

        if asset_type.present? && asset_type == 'deleted'
          if comment.update(
               asset_type: asset_type,
               asset_deleted_by_id: current_admin.id,
               asset_deleted_at: Time.current
             )
            OpenStruct.new(comment: comment, errors: [])
          else
            OpenStruct.new(comment: comment, errors: model_errors(comment))
          end
        end
      end
    end
  end
end

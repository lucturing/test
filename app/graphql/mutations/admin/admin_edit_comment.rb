module Mutations
  module Admin
    class AdminEditComment < BaseMutation
      description 'Edit a comment'

      argument :id, ID, required: true
      argument :asset_type, String, required: false
      argument :sam_rating,
               String,
               required: false,
               description:
                 "CX's rating of the comment."
      argument :cx_feedback_text,
               String,
               required: false,
               description: 'Feedback from CX on this comment'

      argument :asset,
               Types::Input::AssetInputType,
               required: false,
               description: 'An asset to attach to this comment'

      field :comment, Types::AdminCommentType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        asset_type: nil,
        asset: nil,
        sam_rating: nil,
        cx_feedback_text: nil
      )
        return OpenStruct.new(comment: nil, errors: []) unless current_admin

        comment = Comment.find_by(id:)

        unless comment
          return(
            OpenStruct.new(
              comment: nil,
              errors: [error_response('comment', 'could not be found')]
            )
          )
        end

        if comment.external_api_log
          comment.external_api_log.update(
            response_data:
              comment.external_api_log.response_data.merge(sam_rating:)
          )
        end

        comment.update(
          sam_rating:,
          cx_feedback_text:
            cx_feedback_text.presence || comment.cx_feedback_text
        )

        if asset.present? && asset_type.nil?
          comment.update(asset_key: asset.key, asset_type: asset.type)
          return OpenStruct.new(comment: comment.reload, errors: [])
        end

        return unless asset_type.present? && asset_type == 'deleted'

        if comment.update(
          asset_type:,
          asset_deleted_by_id: current_admin.id,
          asset_deleted_at: Time.current
        )
          OpenStruct.new(comment: comment.reload, errors: [])
        else
          OpenStruct.new(comment:, errors: model_errors(comment))
        end
      end
    end
  end
end

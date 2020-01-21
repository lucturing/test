module Mutations
  class DeleteComment < BaseMutation
    description 'Delete a comment'

    field :errors, [Types::ErrorType], null: true

    argument :id, ID, required: true

    def resolve(id:)
      return OpenStruct.new(errors: [error_response('user', 'must be signed in')]) unless current_user

      comment = current_user.authored_comments.find_by(id: id)

      unless comment && comment.creator_id == current_user.id
        return OpenStruct.new(errors: [error_response('id', 'cannot be deleted')])
      end

      if comment.update(deleted_at: Time.now.utc)
        OpenStruct.new(errors: [])
      else
        OpenStruct.new(errors: model_errors(comment))
      end
    end
  end
end

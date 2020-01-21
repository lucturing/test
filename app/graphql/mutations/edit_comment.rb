module Mutations
  class EditComment < BaseMutation
    description 'Edit a comment'

    field :comment, Types::CommentType, null: true
    field :errors, [Types::ErrorType], null: true

    argument :id, ID, required: true
    argument :body, String, required: true

    def resolve(id:, body:)
      return OpenStruct.new(comment: nil, errors: []) unless current_user

      comment = current_user.authored_comments.find_by(id: id)

      return OpenStruct.new(comment: nil, errors: []) unless comment

      comment.body = body

      if comment.save
        OpenStruct.new(comment: comment, errors: [])
      else
        OpenStruct.new(comment: comment, errors: model_errors(comment))
      end
    end
  end
end

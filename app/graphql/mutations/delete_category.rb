module Mutations
  class DeleteCategory < BaseMutation
    description 'Deletes a custom category'

    argument :id, String, required: true

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      category =
        Category.find_by(
          id: id, relationship_id: current_user.relationships.map(&:id)
        )

      unless category
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      unless category.custom?
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('id', "can't be removed")]
          )
        )
      end

      if Categories::Destroyer.new(category: category).process
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(ok: false, errors: model_errors(category))
      end
    end
  end
end

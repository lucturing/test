module Mutations
  class DeleteCategoryTracking < BaseMutation
    description 'Deletes a tracking for a category'

    argument :id,
             String,
             required: true,
             description: 'The ID of the category tracking to delete'

    field :ok, Boolean, null: true
    field :category, Types::CategoryType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            category: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      tracking =
        CategoryTracking.find_by(
          id: id, category: nil, category_id: current_user.categories.pluck(:id)
        )

      unless tracking
        return(
          OpenStruct.new(
            ok: false,
            category: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      category = tracking.category
      if tracking.delete
        OpenStruct.new(ok: true, category: category.reload, errors: [])
      else
        OpenStruct.new(
          ok: false,
          category: nil,
          errors: [error_response('id', 'could not be deleted')]
        )
      end
    end
  end
end

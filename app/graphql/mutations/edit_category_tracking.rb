module Mutations
  class EditCategoryTracking < BaseMutation
    description 'Edit a categories tracking amounts'

    argument :id,
             ID,
             required: true,
             description: 'The category id to change tracking for'
    argument :scope,
             String,
             required: true,
             description:
               'The time-based scope of the tracking, e.g. month or week'
    argument :amount_in_cents,
             Integer,
             required: true,
             description: 'The amount to track to'

    field :category, Types::CategoryType, null: true
    field :category_tracking, Types::CategoryTrackingType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, scope:, amount_in_cents:)
      unless current_user
        return(
          OpenStruct.new(
            category: nil,
            category_tracking: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      category = Category.for_user(current_user).find_by(id: id)

      unless category
        return(
          OpenStruct.new(
            category: nil,
            category_tracking: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      tracking = category.category_trackings.find_by(scope: scope)

      if tracking
        tracking.update(
          amount_in_cents: amount_in_cents,
          last_editor: current_user
        )
      else
        tracking =
          category.category_trackings.create(
            scope: scope,
            amount_in_cents: amount_in_cents,
            creator: current_user,
            last_editor: current_user
          )
      end

      OpenStruct.new(
        category_tracking: tracking,
        category: category.reload,
        errors: []
      )
    end
  end
end

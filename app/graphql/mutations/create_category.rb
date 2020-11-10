module Mutations
  class CreateCategory < BaseMutation
    description 'Creates an category'

    argument :name, String, required: true
    argument :grouping, String, required: true

    field :category, Types::CategoryType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(name:, grouping:)
      unless current_user
        return(
          OpenStruct.new(
            category: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      category = Category.find_by(name: name, grouping: grouping)

      unless category
        category = Category.create(name: name, grouping: grouping)
        current_user.user_categories.create(category: category)
        current_user.partner.user_categories.create(category: category)
      end

      if category.persisted?
        OpenStruct.new(category: category, errors: [])
      else
        OpenStruct.new(category: nil, errors: model_errors(category))
      end
    end
  end
end

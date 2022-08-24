module Mutations
  class CreateCategory < BaseMutation
    description 'Creates an category'

    argument :name, String, required: true
    argument :grouping, String, required: true
    argument :relationship_id, ID, required: false

    field :category, Types::CategoryType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(name:, grouping:, relationship_id: nil)
      unless current_user
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      { name: name, grouping: grouping }.map do |attr, val|
        unless val.present?
          return(
            OpenStruct.new(
              category: nil,
              errors: [error_response(attr, 'must be present')]
            )
          )
        end
      end

      unless grouping.downcase.in?(Category::GROUPINGS)
        return(
          OpenStruct.new(
            category: nil,
            errors: [
              error_response(
                'grouping',
                "must be one of #{Category::GROUPINGS.join(', ')}"
              )
            ]
          )
        )
      end

      rel_id =
        if relationship_id
          current_user.relationships.active.find_by(id: relationship_id)
        else
          current_user.relationships.active.first&.id
        end

      unless rel_id
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('user', 'must have a relationship')]
          )
        )
      end
      clean_name =
        name.include?('#') ? Hashtag.from_hashtag(name) : name.downcase
      category = Category.find_by(name: clean_name, relationship_id: rel_id)

      if category
        return(
          OpenStruct.new(
            category: category,
            errors: [
              error_response('name', "already exists in #{grouping.capitalize}")
            ]
          )
        )
      end

      category =
        Category.create(
          name: clean_name,
          grouping: grouping.downcase,
          relationship_id: rel_id,
          custom: true
        )

      if category.persisted?
        OpenStruct.new(category: category, errors: [])
      else
        OpenStruct.new(category: nil, errors: model_errors(category))
      end
    end
  end
end

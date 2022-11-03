module Mutations
  class EditCategory < BaseMutation
    description 'Edits a category'

    argument :id, String, required: true
    argument :name, String, required: true

    field :category, Types::CategoryType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name:)
      unless current_user
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      { id: id, name: name }.map do |attr, val|
        unless val.present?
          return(
            OpenStruct.new(
              category: nil,
              errors: [error_response(attr, 'must be present')]
            )
          )
        end
      end

      category = Category.for_user(current_user).find_by(id: id)
      unless category
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('id', "can't be found")]
          )
        )
      end

      unless category.custom
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('id', "can't be edited")]
          )
        )
      end

      clean_name =
        name.include?('#') ? Hashtag.from_hashtag(name) : name.downcase

      begin
        category.update(
          name: clean_name,
          hashtag: Hashtag.to_hashtag(clean_name)
        )
      rescue ActiveRecord::RecordNotUnique
        return(
          OpenStruct.new(
            category: nil,
            errors: [error_response('name', 'has already been used')]
          )
        )
      end

      OpenStruct.new(category: category, errors: [])
    end
  end
end

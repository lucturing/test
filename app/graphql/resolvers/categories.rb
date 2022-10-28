module Resolvers
  class Categories < BaseResolver
    type [Types::CategoryType], null: true

    def resolve
      return Category.none unless current_user
      Category.for_user(current_user)
    end
  end
end

module Resolvers
  class ContentBlocks < BaseResolver
    type [Types::ContentBlockType], null: true

    argument :keys, [String], required: true

    def resolve(keys:)
      return ContentBlock.none unless current_user

      ContentBlock.where(key: keys)
    end
  end
end

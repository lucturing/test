module Types
  class ContentBlockType < BaseObject
    description 'Some dynamic content'

    field :id, ID, null: true, description: 'The ID of the block'
    field :content, String, null: true, description: 'The content of the block'
    field :content_type,
          String,
          null: true,
          description: 'The content type of the block'
    field :key, String, null: true, description: 'The lookup key'
    field :created_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'Timestamp of when the block was created'
    field :updated_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'Timestamp of when the block was last updated'
  end
end

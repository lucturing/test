module Types
  class LinkLogType < BaseObject
    description 'Plaid link log records for admins'

    field :id,
          ID,
          null: true,
          description: 'The internal Zeta ID for a link log'

    field :source,
          String,
          null: true,
          description: 'The source of the plaid link'

    field :user_id,
          ID,
          null: true,
          description: 'The user ID associated with the link log'

    field :data,
          String,
          null: true,
          description:
            'The data object of a link log containing expiration, link_token and request_id'
    def data
      @object.data&.to_json
    end

    field :full_name,
          String,
          null: true,
          description: 'Full name of the user that sourced the plaid link'
    def full_name
      @object.user.name
    end

    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: true
  end
end

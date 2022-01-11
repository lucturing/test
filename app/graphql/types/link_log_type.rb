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
  end
end

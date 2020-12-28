module Types
  class BetaEmailType < BaseObject
    description 'Emails on our beta available list'

    field :id, ID, null: true, description: 'The id of the object'
    field :email, String, null: true, description: 'The email on the list'
    field :creator,
          Types::AdminType,
          null: true, description: 'The admin that added to the list'
    field :added_at, String, null: true
    def added_at
      @object.created_at&.iso8601
    end
  end
end

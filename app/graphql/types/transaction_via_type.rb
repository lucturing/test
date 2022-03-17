module Types
  class TransactionViaType < BaseObject
    description 'Information about the object that originated this transaction'

    field :name,
          String,
          null: true,
          description: 'Human-readable description of this object'
    field :id, ID, null: true, description: 'Originating object ID'
    field :type, String, null: true, description: 'Originating object type'
    field :user_has_access,
          Boolean,
          null: true,
          description:
            'Current user has permission to view details about this object'
  end
end

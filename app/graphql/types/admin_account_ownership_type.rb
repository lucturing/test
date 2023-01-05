module Types
  class AdminAccountOwnershipType < BaseObject
    description 'An account ownershipp record for admins'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :user_id, ID, null: true
    field :tp_owner_id, String, null: true
  end
end

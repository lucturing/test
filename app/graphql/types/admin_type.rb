module Types
  class AdminType < BaseObject
    description 'An admin record'

    field :id, ID, null: true
    field :email, String, null: true
    field :first_name, String, null: true
    field :last_name, String, null: true
    field :roles, [String], null: true
  end
end

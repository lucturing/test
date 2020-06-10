module Types
  class AccountApplicationType < BaseObject
    description 'A application for a Zeta account'

    field :id, ID, null: true
    field :status, String, null: true
  end
end

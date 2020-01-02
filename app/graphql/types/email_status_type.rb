module Types
  class EmailStatusType < BaseObject
    description 'Availability of an email address'

    field :authenticatable, Boolean, null: true
    field :registered, Boolean, null: true
    field :pending_invitation_token, String, null: true
  end
end

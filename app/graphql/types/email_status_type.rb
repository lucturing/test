module Types
  class EmailStatusType < BaseObject
    description 'Availability of an email address'

    field :authenticatable, Boolean, null: true
    field :registered, Boolean, null: true
    field :pending_invitation_token, String, null: true
    field :first_name, String, null: true
    field :partner_first_name, String, null: true
    field :beta_listed, Boolean, null: true
  end
end

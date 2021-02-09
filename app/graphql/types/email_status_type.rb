module Types
  class EmailStatusType < BaseObject
    description 'Availability of an email address'

    field :authenticatable,
          Boolean,
          null: true,
          description:
            'If this email can be logged in with in the Zeta universe'
    field :registered,
          Boolean,
          null: true,
          description: 'If this email is already registered in banking'
    field :pending_invitation_token,
          String,
          null: true,
          description: 'The token for a pending invitation for this email'
    field :first_name,
          String,
          null: true,
          description:
            'The first name of the identity associated with this email'
    field :partner_first_name,
          String,
          null: true,
          description:
            'The first name of the partner associated with this email'
    field :beta_listed,
          Boolean,
          null: true,
          description: 'DEPRECATED: If the email is allowed in the Beta program'
  end
end

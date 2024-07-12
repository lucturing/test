module Types
  class InvitationType < BaseObject
    description 'A invitation for a user to join their partner'
    implements Types::Interface::Model

    field :account,
          Types::HouseholdAccountType,
          null: true,
          description:
            'The account this invitation would add the user to (additional owners)'

    field :body, String, null: true

    field :claim_token, String, null: true
    field :claim_url, String, null: true
    field :claim_started_at, GraphQL::Types::ISO8601DateTime, null: true
    field :claimed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :claimed_user_id, ID, null: true, method: :claimer_id
    field :claimer_id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :current_user_is_claiming, Boolean, null: true
    def current_user_is_claiming
      @object.claimer_type == User.name &&
        @object.claimer_id == current_user&.id
    end

    field :declined_at, GraphQL::Types::ISO8601DateTime, null: true
    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :delivered_at, GraphQL::Types::ISO8601DateTime, null: true

    field :email, String, null: true
    field :existing_user_id, ID, null: true
    field :expired_at, GraphQL::Types::ISO8601DateTime, null: true
    field :expires_on,
          GraphQL::Types::ISO8601Date,
          null: true,
          method: :expires_at

    field :first_name, String, null: true
    field :full_claimed_at, GraphQL::Types::ISO8601DateTime, null: true

    field :invitation_type, String, null: true
    field :is_new_to_household,
          Boolean,
          null: true,
          description: 'If the user invited is new to the household'

    field :last_name, String, null: true

    field :phone_number, String, null: true

    field :sender, Types::UserType, null: true
    field :status, String, null: true
    field :subject, String, null: true
    field :verification_code, String, null: true
    def verification_code
      current_admin&.id ? @object.verification_code : nil
    end
  end
end

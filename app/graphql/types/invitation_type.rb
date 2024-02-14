module Types
  class InvitationType < BaseObject
    description 'A invitation for a user to join their partner'
    implements Types::Interface::Model

    field :first_name, String, null: true
    field :last_name, String, null: true
    field :invitation_type, String, null: true
    def initiation_type
      nil
    end

    field :body, String, null: true
    field :claim_url, String, null: true
    field :claimed_at, String, null: true
    def claimed_at
      @object.claimed_at&.iso8601
    end

    field :delivered_at, String, null: true
    def delivered_at
      @object.delivered_at&.iso8601
    end

    field :email, String, null: true
    field :phone_number, String, null: true
    field :subject, String, null: true
    field :sender, Types::UserType, null: true
    field :expires_on, GraphQL::Types::ISO8601Date, null: true
    def expires_on
      nil
    end
  end
end

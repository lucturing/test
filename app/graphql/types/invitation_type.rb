module Types
  class InvitationType < BaseObject
    description 'A invitation for a user to join their partner'
    implements Types::Interface::Model

    field :first_name, String, null: true
    field :last_name, String, null: true
    field :invitation_type, String, null: true

    field :body, String, null: true
    field :claim_url, String, null: true
    field :claim_token, String, null: true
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
    field :expires_on,
          GraphQL::Types::ISO8601Date,
          null: true,
          method: :expires_at
    field :account,
          Types::HouseholdAccountType,
          null: true,
          description:
            'The account this invitation would add the user to (additional owners)'

    # don't expose existing_user unless you use HouseholdMemberType - keep it limited

    field :status, String, null: true
    def status
      if @object.claim_started_at.nil?
        return 'unstarted'
      elsif @object.full_claimed_at.present?
        return 'completed'
      elsif @object.claimed_user_id.present? &&
            @object.account_application_id.nil?
        return 'started'
      elsif @object.claimed_user_id.present? &&
            @object.account_application_id.present?
        return 'delayed'
      else
        nil
      end
    end
  end
end

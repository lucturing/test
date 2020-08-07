module Types
  class AdminUserType < BaseObject
    description 'A user record for admins'

    field :id, ID, null: true
    field :account_applications, [Types::AccountApplicationType], null: true
    field :accounts, [Types::AccountType], null: true
    field :completed_onboarding_at, String, null: true
    def completed_onboarding_at
      @object.completed_onboarding_at&.iso8601
    end
    field :email, String, null: true
    field :first_name, String, null: true
    field :invitations, [Types::InvitationType], null: true
    field :last_name, String, null: true
    field :partner, Types::UserType, null: true
    field :pending_partner_first_name, String, null: true
    field :pending_partner_last_name, String, null: true
    field :pending_relationship_status, String, null: true
    field :phone_number, String, null: true
    field :profile, Types::ProfileType, null: true
    field :relationships, [Types::AdminRelationshipType], null: true

    field :team_name, String, null: true
    field :user_type, String, null: true

    field :created_at, String, null: true
    def created_at
      @object.profile.created_at&.iso8601
    end

    field :anniversary, String, null: true
    def anniversary
      @object.profile.anniversary&.iso8601
    end

    field :street_address_one, String, null: true
    def street_address_one
      @object.profile.street_address_1
    end

    field :street_address_two, String, null: true
    def street_address_two
      @object.profile.street_address_2
    end

    field :city, String, null: true
    def city
      @object.profile.city
    end

    field :state, String, null: true
    def state
      @object.profile.state
    end

    field :zipcode, String, null: true
    def zipcode
      @object.profile.zipcode
    end

    field :ssn_last_four, String, null: true
    def ssn_last_four
      @object.profile.ssn_last_4
    end

    field :date_of_birth, String, null: true
    def date_of_birth
      @object.profile.date_of_birth&.iso8601
    end
  end
end

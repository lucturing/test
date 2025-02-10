module Types
  class AdminUserType < BaseObject
    description 'A user record for admins'

    field :id, ID, null: true
    field :account_applications,
          [Types::AdminAccountApplicationType],
          null: true

    field :active_card_limit_override, Integer, null: true
    def active_card_limit_override
      @object.active_card_limit_override || User::CARD_MAX
    end
    field :person_applications, [Types::AdminPersonApplicationType], null: true
    field :accounts, [Types::AdminAccountType], null: true
    field :active_product_tests, [Types::ProductTestAssignmentType], null: true
    field :cards, [Types::CardType], null: true
    def cards
      @object.cards.not_canceled
    end
    field :card_issue_records, [Types::AdminCardIssueRecordType], null: true
    field :hosted_companions, [Types::AdminCompanionType], null: true
    field :completed_onboarding_at, String, null: true
    def completed_onboarding_at
      @object.completed_onboarding_at&.iso8601
    end

    field :concierge, Types::AdminType, null: true
    field :counterparties, [Types::AdminCounterpartyType], null: true
    field :cohort, Types::CohortType, null: true
    field :device_tokens, [Types::DeviceTokenType], null: true
    field :email, String, null: true
    field :features, [String], null: true
    def features
      @object.enabled_features.map(&:name)
    end
    field :first_name, String, null: true
    field :first_name_updated_at, GraphQL::Types::ISO8601DateTime, null: true
    field :legal_first_name, String, null: true
    field :internal_status, String, null: true
    field :invitations,
          [Types::InvitationType],
          null: true,
          description: 'Invitations this user has sent'
    field :additional_owner_invitations,
          [Types::InvitationType],
          null: true,
          description:
            'Invitations this user has received for additional owners'
    field :is_cab, Boolean, null: true
    field :last_name, String, null: true
    field :locked_at, String, null: true
    field :last_app_version, Integer, null: true
    def locked_at
      @object.locked_at&.iso8601
    end
    field :partner,
          Types::AdminUserType,
          null: true,
          method: :onboarding_partner
    field :pending_partner_first_name, String, null: true
    field :pending_partner_last_name, String, null: true
    field :pending_relationship_status, String, null: true
    field :phone_number, String, null: true
    field :push_balance_updates, Boolean, null: true
    def push_balance_updates
      @object.team_memberships.exists?(push_balance_updates: true)
    end

    field :push_new_charges, Boolean, null: true
    def push_new_charges
      @object.team_memberships.exists?(push_new_charges: true)
    end

    field :push_partner_alerts, Boolean, null: true
    def push_partner_alerts
      @object.team_memberships.exists?(push_partner_alerts: true)
    end
    field :profile, Types::ProfileType, null: true
    field :relationships, [Types::AdminRelationshipType], null: true
    field :seen_ftes, [String], null: true
    field :goals, [Types::GoalType], null: true
    field :team_name, String, null: true
    field :teams, [Types::AdminTeamType], null: true
    field :user_type, String, null: true
    field :zeta_anniversary, GraphQL::Types::ISO8601Date, null: true

    field :address_updated_at, String, null: true
    def address_updated_at
      @object.profile&.address_updated_at&.iso8601
    end

    field :created_at, String, null: true
    def created_at
      @object.profile&.created_at&.iso8601
    end

    field :anniversary, String, null: true
    def anniversary
      @object.profile&.anniversary&.iso8601
    end

    field :street_address_one, String, null: true
    def street_address_one
      @object.profile&.street_address_1
    end

    field :street_address_two, String, null: true
    def street_address_two
      @object.profile&.street_address_2
    end

    field :city, String, null: true
    def city
      @object.profile&.city
    end

    field :state, String, null: true
    def state
      @object.profile&.state
    end

    field :zipcode, String, null: true
    def zipcode
      @object.profile&.zipcode
    end

    field :mailing_street_address_one, String, null: true
    def mailing_street_address_one
      @object.profile&.mailing_street_address_1
    end

    field :mailing_street_address_two, String, null: true
    def mailing_street_address_two
      @object.profile&.mailing_street_address_2
    end

    field :mailing_city, String, null: true
    def mailing_city
      @object.profile&.mailing_city
    end

    field :mailing_state, String, null: true
    def mailing_state
      @object.profile&.mailing_state
    end

    field :mailing_zipcode, String, null: true
    def mailing_zipcode
      @object.profile&.mailing_zipcode
    end

    field :ssn_last_four, String, null: true
    def ssn_last_four
      @object.profile&.ssn_last_4
    end

    field :date_of_birth, String, null: true
    def date_of_birth
      @object.profile&.date_of_birth&.iso8601
    end

    field :existing_pfm, Boolean, null: true
    def existing_pfm
      false
    end

    field :has_bills, Boolean, null: true
    def has_bills
      @object.bills.present?
    end

    field :tax_filings, [Types::TaxFilingType], null: true

    field :household_role,
          String,
          null: true,
          description:
            'Level of permissions the user has for this household - manager, member, etc. Null if not a member of the household' do
      argument :household_id, ID, required: false
    end
    def household_role(household_id: nil)
      return unless household_id.presence

      object.household_users.find_by(household_id:)&.role
    end
  end
end

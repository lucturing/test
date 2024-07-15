module Types
  class UserType < BaseObject
    AVATAR_COLORS = {
      P1: 'B0E6F2',
      P2: 'F1E08A',
      P3: 'E3BDEF',
      P4: 'FFC9A9',
      COMPANION: 'CACACA'
    }
    description 'A user record'
    implements Types::Interface::Model

    field :avatar_color, String, null: true
    def avatar_color
      # In an ideal world, the user could pick their own color...
      if current_user&.id == @object.id
        AVATAR_COLORS[:P1]
        # FOR FUTURE USE: psuedo code
        # elsif object_is_a_companion_for_this_account?
        #   AVATAR_COLORS[:COMPANION]
      elsif context[:current_account].present?
        # get the order of the user in the account
        idx =
          context[:current_account]
            .account_ownerships
            .where.not(user_id: current_user.id)
            .order(:created_at)
            .pluck(:user_id)
            .index(@object.id)

        case idx
        when 0
          AVATAR_COLORS[:P2]
        when 1
          AVATAR_COLORS[:P3]
        when 2
          AVATAR_COLORS[:P4]
        else
          AVATAR_COLORS[:P2]
        end
      else
        AVATAR_COLORS[:P2]
      end
    end

    field :account_applications, [Types::AccountApplicationType], null: true
    def account_applications
      @object.account_applications.not_archived
    end

    field :accounts, [Types::AccountType], null: true
    def accounts
      @object.id == current_user&.id ? @object.accounts : Account.none
    end
    field :astra_user_intent_id, String, null: true
    field :astra_access_token, String, null: true
    field :awaiting_documentation,
          Boolean,
          null: true,
          method: :awaiting_documentation?
    field :completed_onboarding_at, GraphQL::Types::ISO8601DateTime, null: true
    field :email, String, null: true
    field :physical_cards,
          [Types::CardType],
          null: true,
          description:
            'Collection of unterminated virtual cards the current user has for this account'
    def physical_cards
      if @object.id == current_user&.id
        @object.cards.physical.not_canceled
      else
        Card.none
      end
    end
    field :ssn_editable,
          Boolean,
          null: true,
          description: 'If this user is allowed to change their SSN'

    # DEPRECATED
    field :fbo_pending_migration,
          Types::FboPendingMigrationType,
          null: true,
          deprecation_reason: 'FBO Migration no longer necessary'
    def fbo_pending_migration
      nil
    end
    field :features, [String], null: true
    def features
      f = @object.enabled_features.map(&:name)
      if ENV.fetch('APRIL_BANNER_ENABLED', 'false') == 'true'
        f << 'april_banner_enabled'
      end
      f
    end
    field :first_name, String, null: true
    field :legal_first_name, String, null: true
    field :global_id, String, null: true

    field :locked_at, GraphQL::Types::ISO8601DateTime, null: true
    field :lock_title, String, null: true
    field :lock_message, String, null: true

    field :fraud_locked, Boolean, null: true, method: :locked?
    field :fully_closed,
          Boolean,
          null: true,
          method: :fully_closed?,
          description:
            'true/false as to if all the accounts a user has access to are closed'

    field :invitations,
          [Types::InvitationType],
          null: true,
          description: 'Invitations sent by this user'
    field :additional_owner_invitations, [Types::InvitationType], null: true
    def additional_owner_invitations
      @object.additional_owner_invitations.full_claim_eligible
    end

    field :last_name, String, null: true
    field :onboarding_status,
          String,
          null: true,
          description:
            '[DEPRECATED] use zetaOnboardingStatus instead. The original status as to a users completion level of onboarding'
    field :zeta_onboarding_status,
          Types::Enum::ZetaOnboardingStatusType,
          null: true,
          description:
            'The derived status of the user through onboarding and their confirmation of identity and first account application submittal'
    field :partner, Types::UserType, null: true, method: :onboarding_partner
    field :partners, [Types::UserType], null: true
    field :pending_partner_first_name, String, null: true
    field :pending_partner_last_name, String, null: true
    field :pending_relationship_status, String, null: true
    field :pending_partner_date_of_birth, String, null: true
    field :phone_number, String, null: true
    field :preferences, String, null: true
    def preferences
      (@object.preferences || {}).to_json
    end

    field :profile, Types::ProfileType, null: true
    field :referral,
          Types::ReferralLinkType,
          null: true,
          method: :active_referral_link
    field :referral_links,
          [Types::ReferralLinkType],
          null: true,
          method: :active_referral_links
    field :relationships, [Types::RelationshipType], null: true
    field :seen_ftes, [String], null: true
    field :sent_love_note_at, GraphQL::Types::ISO8601DateTime, null: true
    field :showable_special_event,
          String,
          null: true,
          description:
            'A special event (or nil) that the user has not seen yet that they should, e.g. anniversary, birthday, valentines_day'
    field :team_name, String, null: true
    field :temporary_auth_token, String, null: true
    field :timezone, String, null: true

    field :user_type, String, null: true
    field :waitlists, [String], null: true
    def waitlists
      @object.waitlists.map(&:name)
    end
    field :tp_id,
          String,
          null: true,
          method: :last_person_application_external_id

    # DEPRECATED: FBO Migration
    field :requires_fbo_opt_in, Boolean, null: true
    def requires_fbo_opt_in
      nil
    end

    field :requires_fbo_migration, Boolean, null: true
    def requires_fbo_migration
      nil
    end

    field :fbo_opt_in_status, String, null: true
    def fbo_opt_in_status
      nil
    end

    field :prompt_store_review,
          Boolean,
          null: true,
          method: :prompt_store_review?,
          description: 'User is eligible to be prompted for an app-store review'

    field :zeta_anniversary, GraphQL::Types::ISO8601Date, null: true
    field :universal_id,
          String,
          null: true,
          method: :identity_id,
          description: '[DEPRECATED] The global identifier for the user'
    field :identity_id,
          ID,
          null: true,
          description: 'The global identifier for the user'

    field :active_product_tests, [Types::ProductTestAssignmentType], null: true
    field :tax_filings, [Types::TaxFilingType], null: true
    field :current_tax_filing, Types::TaxFilingType, null: true
    field :current_tax_eligibility, String, null: true

    field :info_change_request_id, ID, null: true
    def info_change_request_id
      @object.info_change_requests.most_recent_incomplete&.id
    end
    field :incomplete_info_change_request,
          Types::InfoChangeRequestType,
          null: true

    field :can_apply_for_account,
          Boolean,
          null: true,
          method: :can_apply_for_account?
    field :zeta_team_member, Boolean, null: true, method: :team_member?
    field :zeta_pay_eligible, Boolean, null: true, method: :zeta_pay_eligible?
    field :zeta_pay_account_id, ID, null: true
    def zeta_pay_account_id
      @object.zeta_pay_account&.id
    end

    # TEMPORARY: This is a temporary field; remove once Subscriptions are fully implemented
    field :automation_plus_pricing,
          GraphQL::Types::JSON,
          null: true,
          description:
            'TEMPORARY: This is a temporary field containing pricing data for Automation Plus'
    def automation_plus_pricing
      {
        joint: {
          monthly_price_in_cents: 9_99,
          yearly_price_in_cents: 83_88,
          yearly_discount_percentage: 30,
          yearly_price_per_month: 6_99
        },
        individual: {
          monthly_price_in_cents: 4_99,
          yearly_price_in_cents: 41_88,
          yearly_discount_percentage: 30,
          yearly_price_per_month: 3_49
        }
      }
    end

    field :zeta_tag, String, null: true
    def zeta_tag
      if @object.zeta_pay_eligible? || @object.id == current_user&.id
        @object.zeta_tags.active&.name
      else
        nil
      end
    end
  end
end

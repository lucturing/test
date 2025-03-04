module Types
  class AccountType < BaseObject
    description 'An account record'
    implements Types::Interface::Model

    field :account_type,
          String,
          null: true,
          description: 'The type of account, e.g. individual vs joint'
    field :apy, String, null: true
    def apy
      @object.user_ids.include?(current_user.id) ? @object.apy_string : nil
    end
    field :astra_id, String, null: true
    def astra_id
      @object.account_ownerships.find_by(user: current_user)&.astra_id
    end

    field :next_month_apy, String, null: true
    def next_month_apy
      return unless @object.user_ids.include?(current_user.id)

      @object.next_month_apy_string
    end

    field :max_earnable_apy, String, null: true
    def max_earnable_apy
      return unless @object.user_ids.include?(current_user.id)

      @object.max_earnable_apy_string
    end

    field :bill_reserve_onboarding_status, String, null: true
    def bill_reserve_onboarding_status
      return nil unless current_user.present?

      current_user.bill_reserve_onboarding_status(object)
    end

    field :pending_bill_reserve_funding_transfer,
          [Types::TransferType],
          null: true,
          description: 'Earliest pending transfer that will fund the bill reserve'
    def pending_bill_reserve_funding_transfer
      object.pending_bill_reserve_funding_transfers.order(process_on: :desc).first
    end

    field :bill_suggestions_exist,
          Boolean,
          null: true,
          description: 'Whether or not the account has any active bill suggestions',
          method: :bill_suggestions_exist?

    field :remaining_owner_slots,
          Int,
          null: true,
          description: 'How many more owners can be added to the account'
    field :remaining_companion_slots,
          Int,
          null: true,
          description: 'How many companions can be added to the account'

    field :on_dd_tier,
          Boolean,
          null: true,
          method: :is_vip?,
          description: 'DEPRECATED'
    field :is_vip, Boolean, null: true, method: :is_vip?
    field :is_zeta_plus_subscribed,
          Boolean,
          null: true,
          method: :zeta_plus_subscribed?

    field :features,
          [String],
          null: true,
          description: 'The features enabled for an account',
          method: :enabled_bank_features

    field :fees, [Types::FeeType], null: true

    field :has_had_bill,
          Boolean,
          null: true,
          description:
            'Whether or not the account has ever had a bill created for it'
    field :has_had_goal,
          Boolean,
          null: true,
          description:
            'Whether or not the account has ever had a goal created for it'
    field :has_had_transfer,
          Boolean,
          null: true,
          description:
            'Whether or not the account has ever had a transfer created for it'
    field :recurring_deposit_suggestions_exist,
          Boolean,
          null: true,
          description: 'Whether or not the account has an active automation or automatable deposit',
          method: :recurring_deposit_suggestions_exist?
    field :active_automation_exists,
          Boolean,
          null: true,
          description: 'Whether or not the account has an active automation',
          method: :active_automation_exists?

    field :mask, String, null: true
    def mask
      @object.mask.to_s.rjust(4, '0')
    end

    field :bill_reserve_window_days,
          Int,
          null: true,
          description: 'The number of days the bill reserve indexes to'

    field :bill_reserve_window_end,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'The last day of the current bill reserve window'
    def bill_reserve_window_end
      @object.bill_reserve_window_end(timezone: current_user.timezone)
    end

    field :card, Types::CardType, null: true
    def card
      @object
        .cards
        .not_canceled
        .physical
        .where(user: current_user)
        .order(created_at: :desc)
        .last
    end

    field :cards, [Types::CardType], null: true do
      argument :include_canceled, Boolean, required: false
    end
    def cards(include_canceled: false)
      if @object.user_ids.include?(current_user.id)
        if include_canceled
          Card
            .where(account: @object)
            .where('user_id = ? OR companion_id IS NOT NULL', current_user.id)
            .order(created_at: :desc)
        else
          Card
            .where(account: @object)
            .not_canceled
            .where('user_id = ? OR companion_id IS NOT NULL', current_user.id)
            .order(created_at: :desc)
        end
      else
        Card.none
      end
    end

    field :searchable_cards, [Types::CardType], null: true
    def searchable_cards
      @object
        .cards
        .where(status: [Card::ACTIVE, Card::SUSPENDED])
        .map do |card|
          OpenStruct.new(
            id: card.id,
            name:
              card.virtual? ? card.name : "Physical card ****#{card.last_four}",
            modality: card.modality
          )
        end
    end

    field :team_id, String, null: true
    def team_id
      @object.team&.id
    end
    field :team, Types::TeamType, null: true
    field :companions, [Types::CompanionType], null: true
    def companions
      @object.companions.active
    end

    field :virtual_cards,
          [Types::CardType],
          null: true,
          description:
            'Collection of unterminated virtual cards the current user has for this account'
    def virtual_cards
      @object
        .cards
        .not_canceled
        .virtual
        .where(user: current_user)
        .order(created_at: :desc)
    end

    field :physical_cards,
          [Types::CardType],
          null: true,
          description:
            'Collection of unterminated physical cards the current user has for this account'
    def physical_cards
      Card
        .where(account: @object)
        .not_canceled
        .physical
        .where('user_id = ? OR companion_id IS NOT NULL', current_user.id)
        .order(created_at: :desc)
    end

    field :created_at, GraphQL::Types::ISO8601Date, null: true

    field :initially_funded_at, GraphQL::Types::ISO8601Date, null: true
    field :first_transaction_at, GraphQL::Types::ISO8601Date, null: true

    field :funding_transfer_completed, Boolean, null: true
    field :has_funding_transfer, Boolean, null: true
    def has_funding_transfer
      @object.funding_transfer.present?
    end

    field :counterparties, [Types::CounterpartyType], null: true
    def counterparties
      current_user.counterparties
    end

    field :goals, [Types::GoalType], null: true
    def goals
      @object.goals.active
    end

    field :subaccounts, [Types::Union::SubaccountType], null: true
    def subaccounts
      @object.subaccounts.active
    end

    field :product_name, String, null: true
    def product_name
      @object.account_application&.product
    end

    field :raw_account_number, String, null: true
    def raw_account_number
      @object.user_ids.include?(current_user.id) ? @object.account_number : nil
    end

    field :routing_number, String, null: true
    def routing_number
      @object.user_ids.include?(current_user.id) ? @object.routing_number : nil
    end

    field :users, [Types::UserType], null: true
    def users
      # Makes the account available to the user type as context[:current_account]!
      # https://graphql-ruby.org/queries/executing_queries#scoped-context
      context.scoped_set!(:current_account, @object)
      @object.users
    end
    field :owners, [Types::UserType], null: true, description: 'Account owners'

    field :balances, Types::AccountBalancesType, null: true
    def balances
      @object.user_ids.include?(current_user.id) ? @object.balances : nil
    end

    field :bank_client,
          Types::Enum::BankClientType,
          null: true,
          description: 'The bank client backing this account'

    field :transferrable_type, String, null: true
    def transferrable_type
      'Account'
    end

    field :over_age_threshold, Boolean, null: true, method: :over_age_threshold?
    field :transfer_hold_days, Int, null: true

    field :status, String, null: true
    field :closed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :possible_close_date, GraphQL::Types::ISO8601Date, null: true
    field :close_requested_at, GraphQL::Types::ISO8601DateTime, null: true
    field :abilities,
          [String],
          null: true,
          description: 'Abilities on the account - different by bank client'
    field :locked_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          method: :zeta_locked_at

    field :virtual_card_issuances_left, Integer, null: true
    def virtual_card_issuances_left
      return nil if current_user.blank?

      current_user.virtual_card_issuances_remaining(account: @object)
    end

    field :reached_virtual_card_issuance_velocity_limit, Boolean, null: true
    def reached_virtual_card_issuance_velocity_limit
      return nil if current_user.blank?

      current_user.reached_virtual_card_issuance_velocity_limit?(
        account_id: @object.id
      )
    end
    field :virtual_cards_left_to_issue, Integer, null: true
    def virtual_cards_left_to_issue
      return nil if current_user.blank?

      current_user.total_card_issuances_remaining
    end

    field :zeta_pay_eligible, Boolean, null: true
    field :zeta_pay_limits, [Types::LimitRestrictionType], null: true
    def zeta_pay_limits
      @object
        .limit_restrictions
        .where(limit_type: LimitRestriction::ZETA_PAY_KEY)
        .order(:id)
    end
    field :limit_restrictions,
          [Types::LimitRestrictionType],
          null: true,
          description: 'All limit restrictions applied to the account'

    field :default_physical_card_product,
          Types::CardProductType,
          null: true,
          description: 'The default physical card product for this account'

    field :default_virtual_card_product,
          Types::CardProductType,
          null: true,
          description: 'The default virtual card product for this account'
    def default_virtual_card_product
      @object.default_virtual_card_product(user: current_user)
    end

    field :pending_invitations, [Types::InvitationType], null: true
  end
end

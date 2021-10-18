module Types
  class AccountType < BaseObject
    description 'An account record'
    implements Types::Interface::Model

    field :apy, String, null: true

    def apy
      @object.miser? ? '0.14' : '0.10'
    end

    field :features,
          [String],
          null: true,
          description: 'The features enabled for an account'

    field :mask, Int, null: true
    field :bill_reserve_window_days,
          Int,
          null: true,
          description: 'The number of days the bill reserve indexes to'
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

    field :cards, [Types::CardType], null: true
    def cards
      @object.cards.not_canceled
    end

    field :virtual_cards,
          [Types::CardType],
          null: true,
          description:
            'Collection of virtual cards the current user has for this account'
    def virtual_cards
      @object
        .cards
        .not_canceled
        .virtual
        .where(user: current_user)
        .order(created_at: :desc)
    end

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :initially_funded_at, String, null: true
    def initially_funded_at
      @object.initially_funded_at&.iso8601
    end

    field :funding_transfer_completed, Boolean, null: true
    field :has_funding_transfer, Boolean, null: true
    def has_funding_transfer
      @object.funding_transfer.present?
    end

    field :counterparties, [Types::CounterpartyType], null: true
    def counterparties
      @object.counterparties.for_user(@context[:current_user])
    end

    field :goals, [Types::GoalType], null: true
    def goals
      @object.goals.active
    end

    field :product_name, String, null: true
    def product_name
      @object.account_application&.product
    end

    field :raw_account_number, String, null: true
    def raw_account_number
      @object.account_number
    end

    field :routing_number, String, null: true
    field :users, [Types::UserType], null: true

    field :balances, Types::AccountBalancesType, null: true

    field :bank_client,
          Types::Enum::BankClientType,
          null: true,
          description: 'The bank client backing this account'

    field :transferrable_type, String, null: true
    def transferrable_type
      'Account'
    end

    field :over_age_threshold, Boolean, null: true
    def over_age_threshold
      @object.over_age_threshold?
    end

    field :transfer_hold_days, Int, null: true
    field :closed_at, String, null: true
    def closed_at
      @object.closed_at&.iso8601
    end

    field :possible_close_date, String, null: true
    def possible_close_date
      @object.possible_close_date&.iso8601
    end

    field :close_requested_at, String, null: true
    def close_requested_at
      @object.close_requested_at&.iso8601
    end

    field :abilities,
          [String],
          null: true,
          description: 'Abilities on the account - different by bank client'
  end
end

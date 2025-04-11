module Types
  class AdminAccountType < Types::BaseObject
    field :account_ownerships, [Types::AdminAccountOwnershipType], null: true
    field :account_type, String, null: true
    field :apy, String, null: true, method: :apy_string
    field :next_month_apy, String, null: true, method: :next_month_apy_string
    field :max_earnable_apy,
          String,
          null: true,
          method: :max_earnable_apy_string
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
    field :abilities,
          [String],
          null: true,
          description: 'Abilities on the account - different by bank client'

    field :id, ID, null: true
    field :mask, Int, null: true
    def mask
      @object.mask.to_s.rjust(4, '0')
    end
    field :bank_client, String, null: true
    field :balances, Types::AccountBalancesType, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :companions, [Types::CompanionType], null: true
    def companions
      @object.companions.active
    end
    field :initially_funded_at, GraphQL::Types::ISO8601DateTime, null: true
    field :enabled_bank_features, [String], null: true
    field :features,
          [String],
          null: true,
          description: 'The features enabled for an account',
          method: :enabled_bank_features

    field :bill_reserve_window_days,
          Int,
          null: true,
          description: 'The number of days the bill reserve indexes to'
    field :bill_reserve_target_in_cents, Integer, null: true
    field :cards_issued_at, GraphQL::Types::ISO8601DateTime, null: true

    field :cards, [Types::AdminCardType], null: true

    field :first_debited_at, GraphQL::Types::ISO8601DateTime, null: true

    field :first_transaction_at, GraphQL::Types::ISO8601DateTime, null: true
    field :last_updated_at, GraphQL::Types::ISO8601DateTime, null: true

    field :last_transaction_posted_at,
          GraphQL::Types::ISO8601DateTime,
          null: true

    field :tp_locked, Boolean, null: true
    field :lock_type, String, null: true
    field :zeta_locked_at, GraphQL::Types::ISO8601DateTime, null: true
    field :lock_reason, String, null: true
    field :pod_id, Int, null: true
    def pod_id
      @object.household&.id
    end
    field :household_id, ID, null: true
    def household_id
      @object.household&.id
    end

    field :tp_id, String, null: true

    field :funded, Boolean, null: true
    def funded
      @object.initially_funded_at.present? ||
        (@object.users.pluck(:seen_ftes) || []).flatten.include?('funding')
    end

    field :status, String, null: true
    field :team, Types::TeamType, null: true
    field :users, [Types::AdminUserType], null: true

    # Closure fields
    field :close_requested_at, GraphQL::Types::ISO8601DateTime, null: true
    field :possible_close_date, GraphQL::Types::ISO8601Date, null: true
    field :closed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :closure_reason, String, null: true
    field :closure_initiated_by, String, null: true
    field :closer, Types::AdminType, null: true
    field :close_requester, Types::AdminType, null: true
    field :losses,
          [Types::LossRecordType],
          null: true,
          method: :loss_records,
          description: 'Fraudy losses attributed to this account'
    field :statements, [Types::StatementType], null: true
  end
end

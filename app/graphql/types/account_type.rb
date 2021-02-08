module Types
  class AccountType < BaseObject
    description 'An account record'

    field :id, ID, null: true
    field :mask, Int, null: true
    field :bill_reserve_window_days,
          Int,
          null: true,
          description: 'The number of days the bill reserve indexes to'
    field :cards, [Types::CardType], null: true
    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :initially_funded_at, String, null: true
    def initially_funded_at
      @object.initially_funded_at&.iso8601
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

    field :transferrable_type, String, null: true
    def transferrable_type
      'Account'
    end

    field :over_age_threshold, Boolean, null: true
    def over_age_threshold
      @object.created_at >
        Transfers::CompletionEstimator::AGE_THRESHOLD.days.ago
    end

    field :transfer_hold_days, Int, null: true
    def transfer_hold_days
      threshold = Transfers::CompletionEstimator::AGE_THRESHOLD.days.ago
      if @object.created_at > threshold
        Transfers::CompletionEstimator::NORMAL_HOLD_DAYS
      else
        Transfers::CompletionEstimator::NEW_HOLD_DAYS + 1
      end
    end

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
  end
end

class Types::AdminAccountType < Types::BaseObject
  field :apy, String, null: true

  def apy
    @object.miser? ? '0.14' : '0.10'
  end

  field :abilities,
        [String],
        null: true,
        description: 'Abilities on the account - different by bank client'

  field :id, ID, null: true
  field :mask, Int, null: true
  field :bank_client, String, null: true
  field :created_at, String, null: true
  def created_at
    @object.created_at&.iso8601
  end
  field :initially_funded_at, String, null: true
  def initially_funded_at
    @object.initially_funded_at&.iso8601
  end

  field :features,
        [String],
        null: true,
        description: 'The features enabled for an account'

  field :bill_reserve_window_days,
        Int,
        null: true,
        description: 'The number of days the bill reserve indexes to'
  field :bill_reserve_target_in_cents, Integer, null: true
  field :cards_issued_at, String, null: true
  def cards_issued_at
    @object.cards_issued_at&.iso8601
  end

  field :cards, [Types::CardType], null: true

  field :first_debited_at, String, null: true
  def first_debited_at
    @object.first_debited_at&.iso8601
  end

  field :first_transaction_at, String, null: true
  def first_transaction_at
    @object.first_transaction_at&.iso8601
  end

  field :last_transaction_posted_at, String, null: true
  def last_transaction_posted_at
    @object.last_transaction_posted_at&.iso8601
  end

  field :tp_locked, Boolean, null: true
  field :lock_type, String, null: true
  field :zeta_locked_at, GraphQL::Types::ISO8601DateTime, null: true
  field :lock_reason, String, null: true

  field :tp_id, String, null: true

  field :funded, Boolean, null: true
  def funded
    @object.initially_funded_at.present? ||
      (@object.users.pluck(:seen_ftes) || []).flatten.include?('funding')
  end

  field :status, String, null: true
  field :users, [Types::AdminUserType], null: true

  # Closure fields
  field :close_requested_at, String, null: true
  def close_requested_at
    @object.close_requested_at&.iso8601
  end
  field :possible_close_date, String, null: true
  def possible_close_date
    @object.possible_close_date&.iso8601
  end
  field :closed_at, String, null: true
  def closed_at
    @object.closed_at&.iso8601
  end
  field :closure_reason, String, null: true
  field :closer, Types::AdminType, null: true
  field :close_requester, Types::AdminType, null: true
end

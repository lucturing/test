class Types::AdminAccountType < Types::BaseObject
  field :id, ID, null: true
  field :mask, Int, null: true
  field :created_at, String, null: true
  def created_at
    @object.created_at&.iso8601
  end
  field :initially_funded_at, String, null: true
  def initially_funded_at
    @object.initially_funded_at&.iso8601
  end

  field :bill_reserve_target_in_cents, Integer, null: true
  field :cards_issued_at, String, null: true
  def cards_issued_at
    @object.cards_issued_at&.iso8601
  end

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

  field :funded, Boolean, null: true
  def funded
    @object.initially_funded_at.present? ||
      (@object.users.pluck(:seen_ftes) || []).flatten.include?('funding')
  end

  field :users, [Types::AdminUserType], null: true
end

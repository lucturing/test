class Types::AdminCounterpartyType < Types::BaseObject
  field :account_type, String, null: true
  field :created_at, GraphQL::Types::ISO8601DateTime, null: true
  field :creator, Types::UserType, null: true
  field :zeta_context, String, null: true, method: :context
  field :id, ID, null: true
  field :email, String, null: true
  field :mask, String, null: true
  field :name, String, null: true
  def name
    @object.name || 'My Account'
  end

  field :bank_address, Types::AddressType, null: true
  field :address, Types::AddressType, null: true

  field :name_on_account, String, null: true
  field :plaid_verification_status, String, null: true
  field :usable, Boolean, null: true, method: :usable?

  field :plaid_institution_name, String, null: true
  def plaid_institution_name
    @object.plaid_institution_name || 'My Account'
  end

  field :plaid_account_id, String, null: true
  field :plaid_access_token, String, null: true

  field :logo_base64, String, null: true
  field :brand_color, String, null: true

  field :balances, Types::CounterpartyBalancesType, null: true
  field :linked, Boolean, null: true

  field :scope, String, null: true
  field :updated_at, GraphQL::Types::ISO8601DateTime, null: true

  field :transferrable_type, String, null: true
  def transferrable_type
    'Counterparty'
  end

  field :risk_score, String, null: true
  field :risk_overrider, Types::AdminType, null: true
  field :risk_overrider_id, ID, null: true
  field :risk_updated_at, GraphQL::Types::ISO8601DateTime, null: true
end

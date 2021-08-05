module Types
  class InternalAccountType < BaseObject
    implements Types::Interface::Model
    field :bank_client, String, null: true
    field :key, String, null: true
    field :last_available_balance_in_cents, Integer, null: true
    field :last_current_balance_in_cents, String, null: true
    field :mask, String, null: true
    field :purpose, String, null: true
    field :external_id, String, null: true
  end
end

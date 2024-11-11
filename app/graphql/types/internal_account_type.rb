module Types
  class InternalAccountType < BaseObject
    implements Types::Interface::Model
    field :bank_client, String, null: true
    field :key, String, null: true
    field :mask, String, null: true
    field :purpose, String, null: true
    field :external_id, String, null: true
    field :transferrable_type, String, null: true
    def transferrable_type
      'InternalAccount'
    end
  end
end

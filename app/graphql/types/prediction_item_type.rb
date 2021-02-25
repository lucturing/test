module Types
  class PredictionItemType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Int, null: true
    field :amount_type, String, null: true
    field :code, String, null: true
    field :confidence_score, Int, null: true
    field :created_at, String, null: true
    def created_at
      @object.created_at.iso8601
    end
    field :meta, String, null: true
    field :possible_trans, [Types::TransactionType], null: true
    field :resolution, String, null: true
    field :resolved_at, String, null: true
    def resolved_at
      @object.resolved_at&.iso8601
    end
    field :resolver_type, String, null: true
    field :source_type, String, null: true
    field :source, Types::Union::PredictionItemSourceType, null: true
    field :status, String, null: true
    field :updated_at, String, null: true
    def updated_at
      @object.updated_at.iso8601
    end
    field :account_id, Int, null: true
    field :account, Types::AccountType, null: true
    field :resolver_id, Int, null: true
    field :source_id, Int, null: true
  end
end

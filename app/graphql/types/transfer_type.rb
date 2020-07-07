module Types
  class TransferType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :from_type, String, null: true
    field :from, Types::Union::TransferrableSource, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :to_type, String, null: true
    field :process_at, String, null: true
    def process_at
      @object.process_at&.iso8601
    end

    field :processed_at, String, null: true
    def processed_at
      @object.processed_at&.iso8601
    end

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end

    field :service, String, null: true
    field :creator_id, ID, null: true
    field :creator, Types::UserType, null: true
    field :recurring_transfer, Types::RecurringTransferType, null: true
    field :direction, String, null: true
  end
end

module Types
  class ScheduledTransferType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :frequency, Types::Enum::TransferFrequencyType, null: true

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
  end
end

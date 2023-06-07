module Types
  class DeferredTransferType < BaseObject
    implements Types::Interface::Model
    field :amount_in_cents, Integer, null: true

    field :creator, Types::Union::TransferCreatorType, null: true
    field :from, Types::Union::TransferrableSource, null: true
  end
end

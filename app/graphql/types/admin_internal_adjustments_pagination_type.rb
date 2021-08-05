module Types
  class AdminInternalAdjustmentsPaginationType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :internal_adjustments, [Types::InternalAdjustmentType], null: true
    field :page_count, Integer, null: true
  end
end

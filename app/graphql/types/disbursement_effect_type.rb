module Types
  class DisbursementEffectType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :amount_in_cents, Integer, null: true
    def amount_in_cents
      @object['amountInCents']
    end

    field :to, Types::Union::TransferrableSource, null: true
    def to
      @object['toType'].constantize.find_by(id: @object['toId'])
    end

    field :to_id, ID, null: true
    def to_id
      @object['toId']
    end

    field :to_type, String, null: true
    def to_type
      @object['toType']
    end
  end
end

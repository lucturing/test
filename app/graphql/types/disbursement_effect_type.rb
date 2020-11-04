module Types
  class DisbursementEffectType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :amount_in_cents, Integer, null: true
    def amount_in_cents
      @object['amount_in_cents']
    end

    field :to, Types::Union::TransferrableSource, null: true
    def to
      @object['to_type'].constantize.find_by(id: @object['to_id'])
    end

    field :to_id, ID, null: true
    def to_id
      @object['to_id']
    end

    field :to_type, String, null: true
    def to_type
      @object['to_type']
    end
  end
end

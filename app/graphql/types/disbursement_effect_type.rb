module Types
  class DisbursementEffectType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end

    field :amount_in_cents, Integer, null: true
    def amount_in_cents
      if @object.respond_to?(:amount_in_cents)
        @object.amount_in_cents
      else
        @object['amount_in_cents']
      end
    end

    field :to, Types::Union::TransferrableSource, null: true
    def to
      if @object.respond_to?(:target)
        @object.target
      else
        @object['to_type'].constantize.find_by(id: @object['to_id'])
      end
    end

    field :to_id, ID, null: true
    def to_id
      @object.respond_to?(:target_id) ? @object.target_id : @object['to_id']
    end

    field :to_type, String, null: true
    def to_type
      if @object.respond_to?(:target_type)
        @object.target_type
      else
        @object['to_type']
      end
    end

    field :transfer_id, ID, null: true
    def transfer_id
      @object['transfer_id']
    end

    field :transfer, Types::TransferType, null: true
    def transfer
      if @object['transfer_id'].present?
        ::Transfer.find_by(id: @object['transfer_id'])
      end
    end

    field :error_message, String, null: true
    def error_message
      @object['error_message']
    end
  end
end

module Types
  class DisbursementEffectType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents,
          Integer,
          null: true,
          method: :expected_or_processed_amount_in_cents
    field :error_message, String, null: true
    field :fulfillment_status, String, null: true
    field :lunchlady_amount_in_cents,
          Integer,
          null: true,
          method: :lunchlady_estimated_amount_in_cents
    field :name, String, null: true
    def name
      if current_admin.present?
        object.name
      else
        object.name(user: current_user)
      end
    end
    field :priority, Integer, null: true
    field :realized_amount_in_cents, Integer, null: true
    field :to_id, ID, null: true, method: :target_id
    field :to_type, String, null: true, method: :target_type
    field :to, Types::Union::TransferrableSource, null: true
    def to
      if object.respond_to?(:target)
        object.target
      else
        object['to_type'].constantize.find(object['to_id'])
      rescue StandardError
        nil
      end
    end
    field :transfer_context, Types::Enum::TransferContext, null: true
    field :transfer_id, ID, null: true
    field :transfer, Types::TransferType, null: true
    field :zeta_payee_id, ID, null: true
    field :zeta_payee, Types::ZetaPayeeType, null: true
  end
end

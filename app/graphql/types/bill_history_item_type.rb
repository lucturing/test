module Types
  class BillHistoryItemType < BaseObject
    description "An item in a bill's history (either a transaction or skipped payment)"
    field :id, ID, null: true
    field :item_type, String, null: true
    field :name, String, null: true
    field :status, String, null: true
    field :date, GraphQL::Types::ISO8601Date, null: true
    field :amount_in_cents, Integer, null: true
    field :category, Types::CategoryType, null: true
    field :ownership, String, null: true
    def ownership
      case @object.item_type
      when 'bill_payment'
        skipper_id = @object.bill_payment.skipped_by_id
        skipper_id === current_user.id ? 'personal' : 'partner'
      when 'transaction'
        Transactions::Ownership.new(@object&.tran, current_user).ownership
      else
        nil
      end
    end
  end
end

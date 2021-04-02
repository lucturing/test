module Types
  class BillPaymentType < BaseObject
    description 'A bill payment from an account to a bill counterparty'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :zeta_context, String, null: true
    field :memo, String, null: true
    field :processed_at, String, null: true
    def processed_at
      @object.processed_at&.iso8601
    end

    field :send_date, String, null: true
    def send_date
      @object.send_date&.iso8601
    end

    field :tp_status, String, null: true
    field :account, Types::AccountType, null: true
    field :bill,
          Types::BillType,
          null: true, description: 'The associated bill object'
    field :bill_id,
          ID,
          null: true, description: 'The ID of an associated bill object'

    field :bill_counterparty, Types::BillCounterpartyType, null: true
    field :creator, Types::UserType, null: true
    field :canceler, Types::UserType, null: true
    field :canceled_at, String, null: true
    def canceled_at
      @object.canceled_at&.iso8601
    end

    field :due_date, String, null: true
    def due_date
      @object.due_date&.iso8601
    end

    field :deliver_by_date, String, null: true
    def deliver_by_date
      @object.deliver_by_date&.iso8601
    end

    field :editable, Boolean, null: true
    def editable
      @object.editable?
    end

    field :transaction, Types::TransactionType, null: true
    def transaction
      @object.trans.first
    end

    field :tp_id, String, null: true
    field :will_deliver, Boolean, null: true

    field :error, String, null: true
  end
end

module Types
  class BillPaymentType < BaseObject
    description 'A bill payment from an account to a bill counterparty'

    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :error, String, null: true
    field :from_id, ID, null: true
    field :from_type, String, null: true
    field :from, Types::Union::TransferrableSource, null: true
    field :zeta_context, String, null: true, method: :context
    field :memo, String, null: true
    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :send_date, GraphQL::Types::ISO8601Date, null: true
    def send_date
      nil
    end
    field :tp_status, String, null: true
    def tp_status
      nil
    end
    field :account, Types::AccountType, null: true
    field :bill,
          Types::BillType,
          null: true,
          description: 'The associated bill object'
    field :bill_id,
          ID,
          null: true,
          description: 'The ID of an associated bill object'
    field :bill_counterparty,
          Types::BillCounterpartyType,
          null: true,
          deprecation_reason:
            'Bills are no longer paid through BillCounterparties; use counterpartyId for autopay'
    def bill_counterparty
      ::BillCounterparty.find_by(id: @object.deprecated_bill_counterparty_id)
    end
    field :creator, Types::UserType, null: true
    def creator
      @object.bill&.creator
    end
    field :canceler, Types::UserType, null: true
    field :canceled_at, GraphQL::Types::ISO8601DateTime, null: true
    field :skipped_by, Types::UserType, null: true
    field :skipped_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          method: :user_skipped_at
    field :due_date, GraphQL::Types::ISO8601Date, null: true
    field :original_due_date, GraphQL::Types::ISO8601Date, null: true
    field :deliver_by_date, GraphQL::Types::ISO8601Date, null: true
    def deliver_by_date
      nil
    end
    field :catch_up_amount_in_cents, Integer, null: true
    field :editable, Boolean, null: true, method: :editable?
    field :payable, Boolean, null: true, method: :payable?
    field :taggable, Boolean, null: true, method: :taggable?
    field :status, String, null: true
    field :reserved_in_cents, Integer, null: true
    field :underfunded, Boolean, null: true, method: :underfunded?
    field :underfunded_breadline,
          Boolean,
          null: true,
          method: :underfunded_breadline?
    field :on_track, Boolean, null: true, method: :on_track?

    field :payment_status,
          String,
          null: true,
          description:
            'Human-readable message relating the status of this payment'

    field :object_type, String, null: true
    def object_type
      'BillPayment'
    end

    field :transfer, Types::TransferType, null: true
    field :transactions, [Types::TransactionType], null: true, method: :trans
    field :transaction, Types::TransactionType, null: true
    def transaction
      @object.trans.first
    end
    field :source_synced, Boolean, null: true
    def source_synced
      @object.source_synced_at.present?
    end

    field :tp_id, String, null: true
    def tp_id
      nil
    end
    field :user_edited_amount, Boolean, null: true
    field :will_deliver, Boolean, null: true
    def will_deliver
      nil
    end
  end
end

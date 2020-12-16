module Types
  class TransferType < BaseObject
    field :id, ID, null: true
    field :amount_in_cents, Integer, null: true
    field :canceled_at, String, null: true
    field :from_type, String, null: true
    field :from, Types::Union::TransferrableSource, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :to_type, String, null: true
    field :process_at, String, null: true
    def process_at
      @object.process_at&.iso8601
    end
    field :processed_at, String, null: true
    def processed_at
      @object.processed_at&.iso8601
    end

    field :frequency, String, null: true
    def frequency
      if @object.recurring_transfer
        @object.recurring_transfer.frequency
      else
        'onetime'
      end
    end
    field :service, String, null: true
    field :creator_id, ID, null: true
    field :creator, Types::UserType, null: true
    field :recurring_transfer, Types::RecurringTransferType, null: true
    field :direction, String, null: true
    def direction
      @object.account_direction
    end

    field :transactions, [Types::TransactionType], null: true
    def transactions
      @object.trans
    end
    field :status, String, null: true
    field :editable, Boolean, null: true
    def editable
      @object.editable?
    end

    field :completion_estimate, String, null: true
    def completion_estimate
      @object.completion_estimate&.iso8601
    end

    field :error, String, null: true
    def error
      @object.tp_error || @object.error_message
    end

    field :disbursements, [Types::DisbursementType], null: true
  end
end

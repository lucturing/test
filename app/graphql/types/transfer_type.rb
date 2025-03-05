module Types
  class TransferType < BaseObject
    # 🚨 UPDATE PaydayAutomationTransfer when adding new fields 🚨
    implements Types::Interface::Model
    field :amount_in_cents, Integer, null: true
    field :canceled_at, GraphQL::Types::ISO8601DateTime, null: true

    field :canceled_by_user, Boolean, null: true
    field :cancelation_code, String, null: true
    field :cleared_at, GraphQL::Types::ISO8601DateTime, null: true
    field :completion_estimate, GraphQL::Types::ISO8601Date, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :creator_id, ID, null: true
    field :creator, Types::Union::TransferCreatorType, null: true
    field :direction, String, null: true, method: :account_direction
    field :disbursements, [Types::DisbursementType], null: true
    field :editable, Boolean, null: true
    def editable
      if current_admin.present?
        true
      else
        @object.try(
          :editable_by_user?,
          current_user
        ) || @object.try(:editable?)
      end
    end
    field :eligible_for_retry, Boolean, null: true
    def eligible_for_retry
      @object.retryable_by_user?(current_user)
    end
    field :retryable_by_user, Boolean, null: true
    def retryable_by_user
      @object.retryable_by_user?(current_user)
    end
    field :expected_hold_days, Integer, null: true
    field :error, String, null: true
    def error
      if @object.status == 'canceled'
        @object.error_message || Transfers::TransfersErrors::CANCELED_MESSAGE
      else
        @object.returned_error_object&.message || @object.tp_error ||
          @object.error_message
      end
    end

    field :error_cta, String, null: true
    def error_cta
      @object.returned_error_object&.cta
    end

    field :error_location, String, null: true
    def error_location
      @object.returned_error_object&.location
    end

    field :fee_adjustments,
          [Types::InternalAdjustmentType],
          null: true,
          description: 'Fees that were triggered by this transfer object'

    field :frequency, String, null: true
    def frequency
      if @object.from_bill_payment?
        return @object.source.frequency.presence || 'onetime'
      end

      @object.frequency
    end
    field :from_type, String, null: true
    field :from_id, ID, null: true
    field :from, Types::Union::TransferrableSource, null: true
    def from
      return nil unless @object.from.present?

      if @object.context == PaySomeone::Query::ZETA_PAY_CONTEXT
        @object.from_account.users.include?(current_user) ? @object.from : nil
      else
        @object.from
      end
    end

    field :include_full_available_account_balance, Boolean, null: true
    field :limit_type, String, null: true
    field :memo, String, null: true
    field :notes, String, null: true
    field :object_type, String, null: true
    def object_type
      'Transfer'
    end

    field :wire_approved_by,
          Types::AdminType,
          null: true,
          method: :wire_approved_by
    field :wire_approval_reason, String, null: true

    field :tp_id, String, null: true
    field :process_at,
          GraphQL::Types::ISO8601Date,
          null: true,
          deprecation_reason: 'Use process_on instead',
          method: :process_on
    field :process_on, GraphQL::Types::ISO8601Date, null: true
    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :provider, String, null: true
    field :recurring_transfer, Types::RecurringTransferType, null: true
    field :service, String, null: true
    field :status, String, null: true
    field :to, Types::Union::TransferrableSource, null: true
    field :to_type, String, null: true
    field :to_id, ID, null: true
    field :tp_error, String, null: true
    field :transactions, [Types::TransactionType], null: true
    def transactions
      object.status == Transfer::CANCELED_STATUS ? Tran.none : object.trans
    end

    field :zeta_context, String, null: true, method: :context
    field :zeta_payee, Types::ZetaPayeeType, null: true
    field :bill_payment, Types::BillPaymentType, null: true
    def bill_payment
      return unless @object.source_type == BillPayment.name

      @object.source
    end

    field :user_notes,
          [Types::NoteType],
          null: true,
          description: 'Notes about the transfer made by either user'

    field :owner_avatar_url, String, null: true, method: :owner_avatar_url
    field :owner, Types::UserType, null: true, method: :owner
    field :source, Types::Union::TransferSource, null: true
    def source
      return nil unless @object.source_type == AutomationInstance.name

      @object.source
    end
    field :source_type, String, null: true
    field :is_bill_reserve_funding_transfer, Boolean, null: true
  end
end

module Types
  class BillType < BaseObject
    description 'A bill object'
    implements Types::Interface::Model

    field :amount_basis, String, null: true
    field :amount_in_cents, Integer, null: true
    field :reserve_target_in_cents, Integer, null: true
    field :associatable_bill_payments, [Types::BillPaymentType], null: true do
      argument :transaction_id, ID, required: false
    end

    def associatable_bill_payments(transaction_id: nil)
      if transaction_id.nil?
        return(
          @object.associatable_bill_payments(timezone: current_user.timezone)
        )
      end
      tx = Tran.find_by(id: transaction_id)
      payments =
        @object.associatable_bill_payments(timezone: current_user.timezone)

      if tx&.bill_payment && tx.bill_payment.bill_id == @object.id &&
         !payments.include?(tx&.bill_payment)
        (
          @object.associatable_bill_payments(
            timezone: current_user.timezone
          ) + [tx.bill_payment]
        ).compact
      else
        payments
      end
    end
    field :autopay,
          Boolean,
          null: true,
          description:
            'Whether or not Zeta will attempt to pay this bill automatically'
    field :autopay_enabled_at, String, null: true
    def autopay_enabled_at
      @object.autopay_enabled_at&.iso8601
    end
    field :bill_payments, [Types::BillPaymentType], null: true
    def bill_payments
      if @object.bill_payments.respond_to?(:not_user_canceled_upcoming_payments)
        @object.bill_payments.not_user_canceled_upcoming_payments
      else
        @object.bill_payments
      end
    end
    field :bureau_vendor_id,
          ID,
          null: true,
          description: 'The ID of the bureau vendor of this bill merchant'
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :conversation,
          Types::ConversationType,
          null: true,
          description: 'The root conversation about this bill.'

    field :comments,
          [Types::CommentType],
          null: true,
          description: 'Comments about a bill'
    field :upcoming_or_uncashed_bill_payments,
          [Types::BillPaymentType],
          null: true
    field :bill_payments_for_reserve_list, [Types::BillPaymentType], null: true
    def bill_payments_for_reserve_list
      app_version_supports_past_bill_payments =
        Users::AppVersionGate.new(
          required_version:
            BillReservePresenter::BILL_HISTORY_MINIMUM_APP_VERSION,
          user_version: current_app_version
        ).access_permitted?

      # TODO: Once we no longer need to support older app versions, modify `bill_payments_for_reserve_list`
      if app_version_supports_past_bill_payments
        @object.bill_payments_for_reserve_list(
          include_skipped: Users::AppVersionGate.new(
            required_version: BillReservePresenter::BILL_HISTORY_MINIMUM_APP_VERSION,
            max_version: ENV.fetch(
              'APP_VERSION_WITH_BILL_PAYMENT_HISTORY',
              '7.8.9'
            ),
            user_version: current_app_version
          ).access_permitted?
        )
      else
        @object.bill_payments_for_reserve_list
      end
    end
    field :day_one, Integer, null: true
    field :day_two, Integer, null: true
    field :frequency, Types::Enum::BillFrequencyType, null: true
    field :month_one, Integer, null: true
    field :month_two, Integer, null: true
    field :starts_on, String, null: true
    def starts_on
      @object.starts_on&.iso8601
    end

    field :account, Types::AccountType, null: true
    field :bill_counterparty, Types::BillCounterpartyType, null: true
    def bill_counterparty
      ::BillCounterparty.find_by(id: @object.deprecated_bill_counterparty_id)
    end
    field :category, String, null: true
    field :creator, Types::UserType, null: true
    field :deleter, Types::UserType, null: true
    field :deleted_at, String, null: true
    def deleted_at
      @object.deleted_at&.iso8601
    end

    field :name, String, null: true
    field :emoji, String, null: true
    field :notes, String, null: true
    field :split_data, [Types::BillSplitDataType], null: true

    field :source_id, ID, null: true
    field :source_type, String, null: true
    field :source, Types::Union::BillSourceType, null: true

    field :counterparty, Types::CounterpartyType, null: true
    field :next_bill_payment,
          Types::BillPaymentType,
          null: true,
          method: :next_outstanding_bill_payment
    field :next_unpaid_due_date, GraphQL::Types::ISO8601Date, null: true
    field :next_autopay_bill_payment, Types::BillPaymentType, null: true
    field :is_automated, Boolean, null: true, method: :automated?
    field :bill_payment_for_transaction, Types::BillPaymentType, null: true do
      argument :transaction_id, ID, required: false
    end
    field :schedule, [GraphQL::Types::ISO8601Date], null: true
    field :reserve_mode, String, null: true
    field :bill_reserve, Types::BillReserveType, null: true
    field :user_notes,
          [Types::NoteType],
          null: true,
          description: 'Notes about the bill made by either user'
    field :from, Types::Union::TransferrableSource, null: true

    field :underfunded_breadline, Boolean, null: true do
      argument :target_date, GraphQL::Types::ISO8601Date, required: false
    end
    def underfunded_breadline(target_date: nil)
      @object.underfunded_breadline?
    end

    field :catch_up_amount_in_cents, Integer, null: true do
      argument :target_date, GraphQL::Types::ISO8601Date, required: false
    end

    def catch_up_amount_in_cents(target_date: nil)
      @object.catch_up_amount_in_cents(target_date:)
    end

    field :incoming_contributions,
          [Types::SubaccountContributionType],
          null: true do
            argument :limit, Integer, required: false
          end
    def incoming_contributions(limit: nil)
      contributions = @object.bill_reserve&.incoming_contributions || []
      if limit.present?
        contributions.first(limit)
      else
        contributions
      end
    end
  end
end

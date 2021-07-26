module Types
  class TransactionType < BaseObject
    description 'A transaction record'
    implements Types::Interface::Model

    field :id,
          ID,
          null: true,
          description: "The transaction's unique identifier"

    field :account,
          Types::AccountType,
          null: true,
          description: 'The account that owns this transaction'

    field :account_id,
          ID,
          null: true,
          description: 'The ID of the account that owns this transaction'

    field :amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of the transaction in cents'

    field :applied_rules,
          [Types::RuleType],
          null: true,
          description: 'Any rules that have applied to this transaction'

    field :bill_payment_id,
          ID,
          null: true,
          description: 'The id of the associated bill payment object'

    field :bill_payment,
          Types::BillPaymentType,
          null: true,
          description: 'The associated bill payment object'

    field :category_name,
          String,
          null: true,
          description: 'The category name of the transaction'

    field :category,
          Types::CategoryType,
          null: true,
          description: 'The associated category object'

    field :check_deposit,
          Types::CheckDepositType,
          null: true,
          description: 'A check deposit associated with this transaction'
    field :children,
          [Types::TransactionType],
          null: true,
          description: 'The parent transaction to this one.'

    field :code,
          String,
          null: true,
          description: 'The internal code of the transaction'

    field :comments,
          [Types::CommentType],
          null: true,
          description: 'Comments about a transaction'

    field :description,
          String,
          null: true,
          description: 'The non-editable description of the transaction'

    field :display_date,
          String,
          null: true,
          description: 'The date for display in ISO8601'
    def display_date
      @object.display_date&.iso8601
    end

    field :goal,
          Types::GoalType,
          null: true,
          description: 'A goal associated with this transaction'

    field :merchant_hold_expires_at,
          String,
          null: true,
          description: 'The date that a merchant hold on this amount expires'
    def merchant_hold_expires_at
      @object.merchant_hold_expires_at&.iso8601
    end

    field :name,
          String,
          null: true,
          description: 'The user-editable name of the transaction'

    field :notes,
          [Types::NoteType],
          null: true,
          description: 'Notes about the transaction'

    field :occurred_at,
          String,
          null: true,
          description: 'The date of occurrence in ISO8601'
    def occurred_at
      @object.occurred_at&.to_date&.iso8601
    end

    field :originated_bills,
          [Types::BillType],
          null: true,
          description: 'A bill that was spawned from this transaction'
    def originated_bills
      @object.originated_bills.not_deleted
    end

    field :original_category,
          String,
          null: true,
          description: 'The original category assigned to the transaction'

    field :original_name,
          String,
          null: true,
          description: 'The original name of the transaction'

    field :ownership,
          String,
          null: true,
          description: 'If the ownership is personal or partner'

    field :parent,
          Types::TransactionType,
          null: true,
          description: 'The parent transaction to this one.'
    field :pending,
          Boolean,
          null: true,
          description: 'Indicator of pending (active hold) vs posted state'

    field :transfer,
          Types::TransferType,
          null: true,
          description: 'An associated transfer that originated this object'

    field :transfer_completion_estimate,
          String,
          null: true,
          description: 'The date the associated transfer will be completed'

    field :tp_id,
          ID,
          null: true,
          description:
            'The TP unique identifier associated with the transaction'

    field :tp_ach_id,
          ID,
          null: true,
          description: 'The unique identifier associated with the ACH'

    field :check_deposit_completion_estimate,
          String,
          null: true,
          description: 'The date the associated check deposit will be completed'
    field :source_type,
          String,
          null: true,
          description:
            'The associated object type thats the source of why this transaction exists. If nil, its from a card or external transaction we didnt originate'
    field :source_id,
          ID,
          null: true,
          description:
            'The associated object ID thats the source of why this transaction exists. If nil, its from a card or external transaction we didnt originate'
  end
end

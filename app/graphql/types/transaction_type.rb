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

    field :archived_at,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'The Date the transaction was archived'

    field :archived_reason,
          String,
          null: true,
          description: 'The reason the transaction was archived'

    field :applied_rules,
          [Types::RuleType],
          null: true,
          description: 'Any rules that have applied to this transaction'
    field :bill_id,
          ID,
          null: true,
          description: 'The id of the associated bill payment object'
    def bill_id
      @object.bill&.id
    end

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

    field :conversation,
          Types::ConversationType,
          null: true,
          description: 'The root conversation about this transaction.'

    field :comments,
          [Types::CommentType],
          null: true,
          description: 'Comments about a transaction'

    field :description,
          String,
          null: true,
          description: 'The non-editable description of the transaction'
    field :direct_deposit,
          Boolean,
          null: true,
          description: 'If the tran is flagged as a direct deposit'

    field :display_date,
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'The date for display in ISO8601'

    field :envelope_amount_in_cents,
          Integer,
          null: true,
          description: 'The amount of this transaction that is attributed to the associated subaccount (envelope)'

    field :goal,
          Types::GoalType,
          null: true,
          description: 'A goal associated with this transaction'

    field :subaccount,
          Types::Union::SubaccountType,
          null: true,
          description: 'A subaccount associated with this transaction'

    field :merchant_hold_expires_at,
          GraphQL::Types::ISO8601Date,
          null: true,
          deprecation_reason: 'Merchant holds no longer exist.',
          description:
            '[DEPRECATED] The date that a merchant hold on this amount expires'
    def merchant_hold_expires_at
      nil
    end
    field :hold_type,
          String,
          null: true,
          description: 'The type of hold applied - bank_hold'

    field :hold_release_date,
          GraphQL::Types::ISO8601Date,
          null: true,
          description:
            '(DEPRECATED) When any hold on this transaction is released, dictated by merchant, zeta, transfer completion, check deposit completion',
          method: :scheduled_settlement_at
    field :scheduled_settlement_at,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description:
            'When this transaction is scheduled to have its hold release and settle funds.'

    field :is_automated,
          Boolean,
          null: true,
          description: 'If this transaction is part of an automation'

    field :associated_to_tran_stream,
          Boolean,
          null: true,
          description: 'If this transaction is associated to a transaction stream',
          method: :associated_to_tran_stream?

    field :memories,
          [Types::AssetType],
          null: true,
          description: 'Memory uploads for this transaction'
    def memories
      @object.memories.not_deleted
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
          GraphQL::Types::ISO8601Date,
          null: true,
          description: 'The date of occurrence in ISO8601'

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
    def ownership
      Transactions::Ownership.new(@object, current_user).ownership
    end

    field :owner_avatar_url,
          String,
          null: true,
          description:
            'The image url of the owner avatar if there is an owner' do
      argument :size,
               Integer,
               required: false,
               description:
                 'Size in pixels you would like the image to render at',
               default_value: 120
    end
    field :parent,
          Types::TransactionType,
          null: true,
          description: 'The parent transaction to this one.'
    field :pending,
          Boolean,
          null: true,
          description: 'Indicator of pending (active hold) vs posted state'

    field :recurring_item_stream_id,
          ID,
          null: true,
          description:
            'A recurring item stream this transaction is associated with'

    field :recurring_item_stream,
          Types::RecurringItemStreamType,
          null: true,
          description:
            'DEPRECATED: A recurring item stream this transaction is associated with'

    field :related_automation_instance_id,
          ID,
          null: true,
          description:
            'An automation instance that this transaction is related to, either from NSF or from triggering processing.'

    field :related_automation_instance,
          Types::AutomationInstanceType,
          null: true,
          description:
            'An automation instance that this transaction is related to, either from NSF or from triggering processing.'

    field :rollup,
          Boolean,
          null: true,
          description: 'Indicator of rollup transaction'

    field :transfer,
          Types::TransferType,
          null: true,
          description: 'An associated transfer that originated this object',
          method: :user_accessible_transfer

    field :transfer_completion_estimate,
          GraphQL::Types::ISO8601Date,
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
          GraphQL::Types::ISO8601Date,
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
    field :owner_id,
          ID,
          null: true,
          description: 'The ID of the owner of this transaction'
    field :owner_type,
          String,
          null: true,
          description: 'The class of the owner object'
    field :owner,
          Types::UserType,
          null: true,
          description:
            '[DEPRECATED] The person who originated this transaction. If nil, ownership is shared or indeterminate'
    def owner
      # Makes the account available to the user type as context[:current_account]!
      # https://graphql-ruby.org/queries/executing_queries#scoped-context
      context.scoped_set!(:current_account, @object.account)

      # this doesnt support polymorphic and now companions can own transactions
      @object.owner.is_a?(User) ? @object.owner : nil
    end

    field :owner_v2,
          Types::Union::TransactionOwnerType,
          null: true,
          description: 'The polymorphic owner of this transaction'
    def owner_v2
      context.scoped_set!(:current_account, @object.account)
      @object.owner
    end

    field :recurring_transfer_frequency,
          String,
          null: true,
          description:
            'How often this transfer recurs. If nil, transfer is not recurring'
    field :card_events,
          [Types::CardEventType],
          null: true,
          description:
            'The card event that is the source of the transaction. If nil this transaction was not sourced from a card.'
    field :card,
          Types::CardType,
          null: true,
          description:
            'The card that was used to make this transaction (if applicable)'
    field :merchant_location,
          String,
          null: true,
          description:
            'Location of the merchant where this transaction took place (card transactions only)'

    field :support_conversation,
          Types::ConversationType,
          null: true,
          description: 'A conversation about this transaction with CX.'
    field :transaction_type, String, null: true
    field :status_timeline,
          [Types::TransactionStatusType],
          null: true,
          description: 'Lifecycle stages for this transaction'
    field :via,
          Types::TransactionViaType,
          null: true,
          description: 'Originating object for this transaction'
    def via
      ::Transactions::Via.for(user: current_user, tran: @object)
    end
  end
end

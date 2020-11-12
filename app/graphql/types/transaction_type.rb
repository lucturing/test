module Types
  class TransactionType < BaseObject
    description 'A transaction record'

    field :account,
          Types::AccountType,
          null: true, description: 'The account that owns this transaction'
    field :amount_in_cents,
          Integer,
          null: true, description: 'The amount of the transaction in cents'
    field :occurred_at,
          String,
          null: true, description: 'The date of occurrence in ISO8601'
    def occurred_at
      @object.occurred_at&.to_date&.iso8601
    end

    field :display_date,
          String,
          null: true, description: 'The date for display in ISO8601'
    def display_date
      @object.display_date&.iso8601
    end

    field :id,
          ID,
          null: true, description: "The transaction's unique identifier"
    field :comments,
          [Types::CommentType],
          null: true, description: 'Comments about a transaction'

    field :name,
          String,
          null: true, description: 'The user-editable name of the transaction'
    field :description,
          String,
          null: true,
          description: 'The non-editable description of the transaction'
    field :pending,
          Boolean,
          null: true,
          description: 'Indicator of pending (active hold) vs posted state'

    field :ownership,
          String,
          null: true, description: 'If the ownership is personal or partner'
    def ownership
      'shared'
    end

    field :transfer,
          Types::TransferType,
          null: true,
          description: 'An associated transfer that originated this object'
    field :goal,
          Types::GoalType,
          null: true, description: 'A goal associated with this transaction'
    field :check_deposit,
          Types::CheckDepositType,
          null: true,
          description: 'A check deposit associated with this transaction'
    field :code,
          String,
          null: true, description: 'The internal code of the transaction'

    field :transfer_completion_estimate,
          String,
          null: true,
          description: 'The date the associated transfer will be completed'
    def transfer_completion_estimate
      return nil unless @object.transfer_id
      @object.transfer&.completion_estimate&.iso8601
    end
  end
end

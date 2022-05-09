module Types
  class GoalType < BaseObject
    description 'A goal record'
    implements Types::Interface::Model
    field :account_id, ID, null: true
    field :account, Types::AccountType, null: true

    field :archived_at, String, null: true
    def archived_at
      @object.archived_at&.iso8601
    end
    field :archiver, Types::UserType, null: true
    field :autosave_after_completion, Boolean, null: true
    field :goal_type, String, null: true
    field :completed, Boolean, null: true
    def completed
      @object.completed_at.present?
    end
    field :nickname, String, null: true
    field :emoji, String, null: true
    field :target_amount_in_cents, Integer, null: true
    field :target_date, String, null: true
    def target_date
      @object.target_date&.iso8601
    end

    field :creator, Types::UserType, null: true
    field :balance_in_cents, Integer, null: true

    field :ledger_items, [Types::LedgerItemType], null: true

    field :incoming_recurring_transfers,
          [Types::RecurringTransferType],
          null: true
    field :transferrable_type, String, null: true
    def transferrable_type
      'Goal'
    end

    field :completed_at, String, null: true
    def completed_at
      @object.completed_at&.iso8601
    end

    field :funded_full_at, String, null: true
    def funded_full_at
      @object.funded_full_at&.iso8601
    end

    field :funded_half_at, String, null: true
    def funded_half_at
      @object.funded_half_at&.iso8601
    end

    field :funded_three_quarters_at, String, null: true
    def funded_three_quarters_at
      @object.funded_three_quarters_at&.iso8601
    end

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
  end
end

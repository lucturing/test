module Types
  class GoalType < BaseObject
    description 'A goal record'
    implements Types::Interface::Model
    field :account_id, ID, null: true
    field :account, Types::AccountType, null: true

    field :archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :soft_archived_at, GraphQL::Types::ISO8601DateTime, null: true
    field :archiver, Types::UserType, null: true
    field :autosave_after_completed, Boolean, null: true
    field :goal_type, String, null: true
    field :completed, Boolean, null: true
    def completed
      @object.completed_at.present?
    end
    field :nickname, String, null: true
    field :emoji, String, null: true
    field :target_amount_in_cents, Integer, null: true
    field :target_date, GraphQL::Types::ISO8601Date, null: true
    field :team, Types::TeamType, null: true
    field :creator, Types::UserType, null: true
    field :balance_in_cents, Integer, null: true
    field :balance_in_cents_at_close, Integer, null: true
    field :card_spend_from_rules,
          [Types::RuleType],
          null: true,
          description: 'Rules that spend from this goal'
    field :cards_that_spend_from,
          [Types::CardType],
          null: true,
          description: 'Cards that spend from this goal'

    field :ledger_items, [Types::LedgerItemType], null: true

    field :incoming_recurring_transfers,
          [Types::RecurringTransferType],
          null: true
    field :incoming_automations,
          [Types::AutomationType],
          null: true
    field :incoming_contributions,
          [Types::SubaccountContributionType],
          null: true do
            argument :limit, Integer, required: false
          end
    def incoming_contributions(limit: nil)
      limit.present? ? @object.incoming_contributions.first(limit) : @object.incoming_contributions
    end
    field :is_automated, Boolean, null: true, method: :automated?
    field :has_autosave, Boolean, null: true
    def has_autosave
      @object.incoming_recurring_transfers.exists?
    end

    field :transferrable_type, String, null: true
    def transferrable_type
      'Goal'
    end

    field :skip_milestone_notifications, Boolean, null: true

    field :completed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :funded_full_at, GraphQL::Types::ISO8601DateTime, null: true
    field :funded_half_at, GraphQL::Types::ISO8601DateTime, null: true
    field :funded_three_quarters_at, GraphQL::Types::ISO8601DateTime, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :notes,
          [Types::NoteType],
          null: true,
          description: 'Notes about the goal'
    field :conversation,
          Types::ConversationType,
          null: true,
          description: 'The root conversation about this transaction.'

    field :comments,
          [Types::CommentType],
          null: true,
          description: 'Comments about a transaction'
    field :position, Integer, null: true
    def position
      @object
        .subaccount_user_preferences
        .find_by(user: @context[:current_user])
        &.position || 100
    end
  end
end

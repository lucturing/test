module Types
  class GoalType < BaseObject
    description 'A goal record'

    field :id, ID, null: true
    field :archived_at, String, null: true
    def archived_at
      @object.archived_at&.iso8601
    end
    field :archiver, Types::UserType, null: true
    field :goal_type, String, null: true
    field :completed, Boolean, null: true
    def completed
      @object.completed_at.present?
    end
    field :nickname, String, null: true
    field :target_amount_in_cents, Integer, null: true
    field :target_date, String, null: true
    def target_date
      @object.target_date&.iso8601
    end

    field :creator, Types::UserType, null: true
    field :balance_in_cents, Integer, null: true

    field :incoming_scheduled_transfers,
          [Types::ScheduledTransferType],
          null: true
  end
end

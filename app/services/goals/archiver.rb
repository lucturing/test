module Goals
  class Archiver
    attr_reader :goal, :user, :xfer

    def initialize(goal:, user:)
      @goal = goal
      @user = user
    end

    def process
      unless goal.user_ids.include?(user.id.to_s)
        raise UnauthorizedError.new(
                "#{user.id} doesnt have permission to archive Goal ##{goal.id}"
              )
      end
      cancel_pending_transfers
      cancel_recurring_transfers
      transfer_funds_to_general

      goal.update(archiver: user, archived_at: Time.now.utc)
    end

    def general_goal
      @general_goal ||=
        user.goals.where(goal_type: 'general').order(:created_at).first ||
          Goal.create(
            nickname: 'General',
            goal_type: 'general',
            creator: goal.creator,
            user_ids: goal.user_ids,
            target_amount_in_cents: 0
          )
    end

    private

    def cancel_pending_transfers
      Transfer.where(from: goal).or(Transfer.where(to: goal)).unprocessed
        .map { |xfer| xfer.cancel!(by_user: user) }
    end

    def cancel_recurring_transfers
      RecurringTransfer.where(from: goal).or(RecurringTransfer.where(to: goal))
        .active.map do |rt|
        RecurringTransfers::Destroyer.new(recurring_transfer: rt, user: user)
          .process
      end
    end

    def transfer_funds_to_general
      return true if goal.balance_in_cents == 0
      @xfer =
        Transfer.create(
          amount_in_cents: goal.balance_in_cents,
          creator: user,
          from: goal,
          to: general_goal,
          service: 'standard'
        )
      Transfers::Processor.new(transfer: xfer).process
    end
  end
end

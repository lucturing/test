module Goals
  class Archiver
    attr_reader :goal, :user, :xfer, :skip_notifications, :archive_type

    def initialize(
      goal:,
      user:,
      skip_notifications: false,
      archive_type: 'hard'
    )
      @goal = goal
      @user = user
      @skip_notifications = skip_notifications
      @archive_type = archive_type
    end

    def process
      unless goal.user_ids.include?(user.id)
        raise UnauthorizedError.new(
                "#{user.id} doesnt have permission to archive Goal ##{goal.id}"
              )
      end
      cancel_pending_transfers
      cancel_recurring_transfers
      transfer_funds_to_checking

      if archive_type == 'hard'
        goal.update(archiver: user, archived_at: Time.now.utc)
      elsif archive_type == 'soft'
        goal.update(archiver: user, soft_archived_at: Time.now.utc)
      end
    end

    def primary_account
      @primary_account ||= goal.account
    end

    def cancel_pending_transfers
      Transfer
        .where(from: goal)
        .or(Transfer.where(to: goal))
        .unprocessed
        .map do |xfer|
          xfer.skip_notifications = skip_notifications
          xfer.cancel!(by_user: user)
        end
    end

    def cancel_recurring_transfers
      RecurringTransfer
        .where(from: goal)
        .or(RecurringTransfer.where(to: goal))
        .active
        .map do |rt|
          RecurringTransfers::Destroyer.new(recurring_transfer: rt, user: user)
            .process
        end
    end

    def transfer_funds_to_checking
      return true if goal.balance_in_cents == 0
      @xfer =
        Transfer.create(
          amount_in_cents: goal.balance_in_cents,
          creator: user,
          from: goal,
          to: primary_account,
          service: 'standard',
          skip_notifications: skip_notifications
        )
      Transfers::Processor.new(transfer: xfer).process
    end
  end
end

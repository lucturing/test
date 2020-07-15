module Counterparties
  class Destroyer
    attr_reader :counterparty, :user

    def initialize(counterparty:, user:)
      @counterparty = counterparty
      @user = user
    end

    def process
      cancel_pending_transfers
      cancel_recurring_transfers
      counterparty.update(deleted_at: Time.now.utc, deleted_by_id: user.id)
      true
    end

    private

    def cancel_pending_transfers
      Transfer.where(from: counterparty).or(Transfer.where(to: counterparty))
        .unprocessed.map { |xfer| xfer.cancel!(by_user: user) }
    end

    def cancel_recurring_transfers
      RecurringTransfer.where(from: counterparty).or(
        RecurringTransfer.where(to: counterparty)
      ).active.map do |rt|
        RecurringTransfers::Destroyer.new(recurring_transfer: rt, user: user)
          .process
      end
    end
  end
end

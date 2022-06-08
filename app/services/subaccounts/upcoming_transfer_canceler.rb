module Subaccounts
  class UpcomingTransferCanceler
    attr_reader :subaccount, :canceler, :skip_notifications
    def initialize(subaccount:, canceler:, skip_notifications: false)
      @subaccount = subaccount
      @canceler = canceler
      @skip_notifications = skip_notifications
    end

    def process
      cancel_pending_transfers
      cancel_recurring_transfers
    end

    private

    def cancel_pending_transfers
      Transfer
        .where(from: subaccount)
        .or(Transfer.where(to: subaccount))
        .unprocessed
        .map do |xfer|
          xfer.skip_notifications = skip_notifications
          xfer.cancel!(by_user: canceler)
        end
    end

    def cancel_recurring_transfers
      RecurringTransfer
        .where(from: subaccount)
        .or(RecurringTransfer.where(to: subaccount))
        .active
        .map do |rt|
          RecurringTransfers::Destroyer.new(
            recurring_transfer: rt,
            user: canceler
          ).process
        end
    end
  end
end

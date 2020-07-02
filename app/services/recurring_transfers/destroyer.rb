module RecurringTransfers
  class Destroyer
    attr_reader :xfer, :user

    def initialize(recurring_transfer:, user:)
      @xfer = recurring_transfer
      @user = user
    end

    # @todo:
    # - never delete the object
    # - deactivate any pending unprocessed transfers
    # - flag as archived
    def process
      xfer.update(deleted_at: Time.now.utc, deleted_by_id: user.id)
      xfer.transfers.unprocessed.map(&:destroy)
      true
    end
  end
end

module Counterparties
  class Destroyer
    attr_reader :counterparty, :user

    def initialize(counterparty:, user:)
      @counterparty = counterparty
      @user = user
    end

    # @todo:
    # - never delete the object
    # - deactivate any scheduled transfers
    # - deactivate any pending unprocessed transfers
    # - flag as archived
    def process
      counterparty.update(deleted_at: Time.now.utc, deleted_by_id: user.id)
      true
    end
  end
end

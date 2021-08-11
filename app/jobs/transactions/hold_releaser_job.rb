module Transactions
  class HoldReleaserJob < ActiveJob::Base
    queue_as :urgent

    def perform(id: nil)
      if id
        tx = Tran.find_by(id: id)
        return unless tx
        HoldReleaser.new(tx: tx).process
      else
        HoldReleaser.enqueue_hold_releases
      end
    end
  end
end

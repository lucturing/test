module Transactions
  module Backfills
    class StatusTimelineJob < ActiveJob::Base
      queue_as :medium

      def perform(account_id:)
        txes =
          Tran
            .where(account_id: account_id)
            .where('occurred_at >= ?', 31.days.ago)
            .where('status_timeline = ?', '[]')
        txes.map(&:update_status_timeline)
        txes.map(&:save)
      end
    end
  end
end

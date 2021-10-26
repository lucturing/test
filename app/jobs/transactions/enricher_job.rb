module Transactions
  class HoldReleaserJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      tx = Tran.find_by(id: id)
      return unless tx
      Enricher.new(transactions: [tx], account: tx.account).process
    end
  end
end

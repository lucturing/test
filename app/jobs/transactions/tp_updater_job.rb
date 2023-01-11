module Transactions
  class TpUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      tx = Tran.find(id)

      if TpUpdater.new(tx: tx).process
        return true
      else
        raise SafeJobRetryError
      end
    end
  end
end

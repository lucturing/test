module Transactions
  class TpUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      return true if ENV['SERVER_ENV'] == 'preprod'
      tx = Tran.find(id)

      if TpUpdater.new(tx: tx).process
        return true
      else
        raise SafeJobRetryError
      end
    end
  end
end

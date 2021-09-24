module FboMigration
  class SubaccountReplenishmentJob < ActiveJob::Base
    queue_as :low
    sidekiq_options retry: false

    def perform(tx_id:, retry_later: true)
      @tx = Tran.find(tx_id)
      @account = tx.account
      if account.funding_transfer.blank? || account.funding_transfer_completed?
        return
      end

      if retry_later
        if account_balance_sufficent_for_replenishment?
          process_tx
        else
          self
            .class
            .set(wait: 5.minutes)
            .perform_later(tx_id: tx_id, retry_later: false)
        end
      else
        process_tx
      end
    end

    private

    attr_reader :tx, :account

    def account_balance_sufficent_for_replenishment?
      account.available_balance(realtime: true) >=
        account.funding_transfer.amount_in_cents
    end

    def process_tx
      FboMigration::FundsTransferCompletionHandler.new(tx: tx).process
    end
  end
end

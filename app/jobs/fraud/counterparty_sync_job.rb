module Fraud
  class CounterpartySyncJob < ActiveJob::Base
    queue_as :low

    def perform(id: nil)
      if id
        cp = Counterparty.find_by(id: id)
        if cp
          cp.update(plaid_status: plaid_status(cp))
          case cp.plaid_status
          when 'ready'
            sync(cp)
          when 'not_ready', 'unknown', 'retry'
            raise(
              SafeJobRetryError,
              "Counterparty ##{cp.id} has plaid_status #{cp.plaid_status}, retrying"
            )
          else
            cp.flag_unlinked
          end
        end
      else
        Fraud::CounterpartySync.enqueue_pending
      end
    end

    def plaid_status(cp)
      PlaidApi::Transactions
        .new(keyset: cp.plaid_client)
        .product_status(access_token: cp.plaid_access_token)
    end

    def sync(cp)
      Fraud::CounterpartySync.new(
        counterparty: cp,
        full_sync: cp.sardine_initially_synced_at.blank?
      ).process
    end
  end
end

module Counterparties
  class RecurringSync
    attr_reader :counterparty, :client, :results

    delegate :id,
             :plaid_access_token,
             :plaid_account_id,
             :plaid_client,
             :plaid_status,
             :plaid_data_first_load_at,
             to: :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
      @client = PlaidApi::Recurring.new(keyset: plaid_client)
      @results = []
    end

    def process
      return false unless counterparty.plaid_access_token

      if !plaid_status || plaid_status.in?(%w[not_ready unknown retry])
        counterparty.update(
          plaid_status: client.product_status(access_token: plaid_access_token)
        )
      end

      if plaid_status == 'ready'
        sync_data
        RecurringItemStreams::Enricher.new(items: results).process
      elsif plaid_status.in?(%w[not_ready unknown retry])
        Counterparties::PlaidRecurringTxSyncJob
          .set(wait_until: 1.minute.from_now)
          .perform_later(id:)
      end
    end

    def sync_data
      @transactions =
        recurring_data.outflow_streams.map do |data|
          up = ExternalTransactions::PlaidRecurringUpserter.new(
            source: counterparty,
            data: JSON.parse(data.to_json) # go to json and back to hash b/c Plaid object
          )
          up.process
          @results << up.item if up.item.persisted?
        end
    end

    def recurring_data
      @recurring_data ||=
        client.get(
          access_token: plaid_access_token,
          account_ids: [plaid_account_id]
        )
    end
  end
end
